import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../series_progress/domain/series_progress.dart';
import '../../series_progress/presentation/series_progress_section.dart' show seriesPlace;
import 'home_book_card.dart';

/// Continue your series: the next book of each series in progress, one card
/// each, in a sideways row like Recommended for you.
class ContinueSeriesSection extends StatelessWidget {
  const ContinueSeriesSection({required this.next, super.key});

  /// From [continueYourSeries].
  final List<(SeriesProgress, SeriesBook)> next;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      key: const Key('continue-your-series'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChapterSectionHeader(title: l10n.homeContinueYourSeries),
        HomeCardRow(
          key: const Key('continue-your-series-row'),
          cards: [for (final (series, book) in next) _card(context, l10n, series, book)],
        ),
      ],
    );
  }

  Widget _card(
    BuildContext context,
    AppLocalizations l10n,
    SeriesProgress series,
    SeriesBook book,
  ) {
    // Only offered when no later book of the series is in the library.
    final owned = book.state != SeriesBookState.notInLibrary;
    final key = book.workKey;
    return HomeBookCard(
      key: ValueKey('next-in-series-${series.seriesId}'),
      title: book.title,
      detail: l10n.homeSeriesBook(seriesPlace(l10n, book), series.name),
      coverUrl: book.coverUrl,
      note: owned ? l10n.libraryInLibrary : l10n.homeNotInLibrary,
      noteIcon: owned ? Icons.check_rounded : Icons.add_circle_outline_rounded,
      onTap: key == null ? null : () => unawaited(context.push(AppRoutes.book(key))),
    );
  }
}
