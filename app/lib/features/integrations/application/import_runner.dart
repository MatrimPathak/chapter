import 'dart:async';
import 'dart:math' show min;

import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../catalog/domain/catalog_repository.dart';
import '../../library/domain/isbn_editions.dart';
import '../../library/domain/library_models.dart';
import '../../library/domain/library_repository.dart';
import '../../library/presentation/library_providers.dart' show bookSummaryOf, userEditionOf;
import '../../scanner/domain/isbn.dart';
import '../data/import_queue.dart';
import '../domain/csv_parser.dart';
import '../domain/kindle_clippings.dart';
import '../domain/reading_import.dart';

enum _Outcome { done, unmatched, rateLimited, retryLater }

/// Works through the import queue. Everything here is contained: a failure
/// pauses the import and never reaches the rest of the app.
///
/// Matching is strict on purpose: the ISBN, or the exact title and an author in
/// common. A missed book is listed for the reader; a wrong book would corrupt
/// their history.
///
/// The ISBN decides the edition, as everywhere else: a row's ISBN is kept as
/// the reader's edition even when the catalog doesn't list it, and a book no
/// catalog knows is added by hand under it. Rows without an ISBN are added
/// without an edition, to be chosen later.
class ImportRunner {
  ImportRunner({
    required ImportQueue queue,
    required CatalogRepository catalog,
    required LibraryRepository library,
    Future<void> Function(Duration)? wait,
    this.rateLimitPause = const Duration(seconds: 60),
    this.firstRetryPause = const Duration(seconds: 30),
    this.retryPause = const Duration(minutes: 5),
  }) : _queue = queue,
       _catalog = catalog,
       _library = library,
       _wait = wait ?? Future<void>.delayed;

  final ImportQueue _queue;
  final CatalogRepository _catalog;
  final LibraryRepository _library;
  final Future<void> Function(Duration) _wait;
  final Duration rateLimitPause;
  final Duration firstRetryPause;

  /// The longest wait between attempts while lookups keep failing.
  final Duration retryPause;

  /// Lookups at once. The server limits lookups per minute anyway.
  static const concurrency = 3;

  Future<void>? _running;
  bool _disposed = false;

  void dispose() => _disposed = true;

  /// Runs until the queue is empty or something asks it to stop. Safe to call
  /// at any time; a call during a run just joins it.
  Future<void> run() => _running ??= _run().whenComplete(() => _running = null);

  Future<void> _run() async {
    var failures = 0;
    try {
      while (!_disposed) {
        final rows = await _queue.next(concurrency);
        if (rows.isEmpty) return;
        final outcomes = await Future.wait(rows.map(_process));
        if (_disposed) return;
        if (outcomes.contains(_Outcome.retryLater)) {
          // Offline or the catalog is down: leave the rest queued. Often it's
          // brief (a slow cold start), so wait little at first, up to retryPause.
          failures++;
          final pause = firstRetryPause * (1 << min(failures - 1, 16));
          await _wait(pause < retryPause ? pause : retryPause);
          continue;
        }
        failures = 0;
        if (outcomes.contains(_Outcome.rateLimited)) await _wait(rateLimitPause);
      }
    } on Object {
      // The local database failed. The queue is intact; the next run resumes it.
    }
  }

  Future<_Outcome> _process(ImportedBook book) async {
    final _Outcome outcome;
    try {
      outcome = await _resolve(book);
    } on Object {
      return _Outcome.retryLater;
    }
    if (outcome == _Outcome.unmatched) await _queue.markUnmatched(book.key);
    return outcome;
  }

  Future<_Outcome> _resolve(ImportedBook book) async {
    final isbn = book.isbn == null ? null : Isbn.normalize(book.isbn!);
    if (isbn != null) {
      switch (await _catalog.lookupIsbn(isbn)) {
        case Ok(:final value):
          await _add(book, value.work, _editionFor(book, value.work, isbn));
          return _Outcome.done;
        case Err(:final failure):
          // Not known by ISBN: try the title. Anything else is temporary.
          if (failure is! NotFoundFailure && failure is! ValidationFailure) {
            return _temporary(failure);
          }
      }
    }
    return _resolveByTitle(book, isbn);
  }

  /// [isbn] is the row's, when the catalog didn't know it: a book found by
  /// title keeps it as the reader's edition, and one not found at all is
  /// added by hand under it.
  Future<_Outcome> _resolveByTitle(ImportedBook book, String? isbn) async {
    Future<_Outcome> notFound() async {
      if (isbn == null) return _Outcome.unmatched;
      await _addByHand(book, isbn);
      return _Outcome.done;
    }

    final author = book.authors.firstOrNull ?? '';
    final SearchPage page;
    switch (await _catalog.search('${book.title} $author'.trim())) {
      case Ok(:final value):
        page = value;
      case Err(:final failure):
        return failure is NotFoundFailure || failure is ValidationFailure
            ? notFound()
            : _temporary(failure);
    }
    final title = normalizeTitle(book.title);
    final match = page.results.where((s) {
      if (normalizeTitle(s.title) != title) return false;
      return author.isEmpty || sharesAuthor(author, s.authors);
    }).firstOrNull;
    if (match == null) return notFound();

    final id = match.id;
    final target = id != null ? WorkById(id) : WorkByRef(match.ref);
    switch (await _catalog.getWork(target)) {
      case Ok(:final value):
        await _add(book, value, isbn == null ? null : _editionFor(book, value, isbn));
        return _Outcome.done;
      case Err(:final failure):
        return failure is NotFoundFailure ? notFound() : _temporary(failure);
    }
  }

  static _Outcome _temporary(Failure failure) =>
      failure is RateLimitedFailure ? _Outcome.rateLimited : _Outcome.retryLater;

  /// The work's edition with [isbn], or the reader's own record of it with
  /// the page count from their export.
  static CatalogEdition _editionFor(ImportedBook book, CatalogWork work, String isbn) {
    final edition = editionForIsbn(work, isbn);
    return edition.id == isbnEditionId(isbn) && book.pageCount != null
        ? edition.copyWith(pageCount: book.pageCount)
        : edition;
  }

  Future<void> _add(ImportedBook book, CatalogWork work, CatalogEdition? edition) async {
    // The edition being added sets the cover and pages, as when scanning.
    final summary = bookSummaryOf(work, edition: edition);
    final outcome = await _library.importBook(
      workId: work.id,
      book: BookSummary(
        title: summary.title,
        subtitle: summary.subtitle,
        authorNames: summary.authorNames,
        coverUrl: summary.coverUrl,
        pageCount: summary.pageCount ?? book.pageCount,
        seriesId: summary.seriesId,
        seriesName: summary.seriesName,
        seriesPosition: summary.seriesPosition,
        genres: summary.genres,
        firstPublishedYear: summary.firstPublishedYear,
      ),
      imported: book,
      edition: edition == null ? null : userEditionOf(edition, owned: book.owned),
    );
    await _queue.markDone(book.key, outcome);
  }

  /// No catalog knows the book: add it as the export describes it, under its
  /// ISBN, like one typed in by hand.
  Future<void> _addByHand(ImportedBook book, String isbn) async {
    final workId = manualWorkId(isbn);
    final outcome = await _library.importBook(
      workId: workId,
      book: BookSummary(title: book.title, authorNames: book.authors, pageCount: book.pageCount),
      imported: book,
      edition: UserEdition(
        editionId: isbnEditionId(isbn),
        workId: workId,
        format: 'other',
        owned: book.owned,
        isbn13: isbn,
        pageCount: book.pageCount,
      ),
    );
    await _queue.markDone(book.key, outcome);
  }
}
