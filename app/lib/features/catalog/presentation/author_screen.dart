import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/refresh.dart';
import '../../../app/router/routes.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../library/presentation/library_providers.dart';
import '../domain/catalog_models.dart';
import 'catalog_detail_providers.dart';
import 'catalog_error.dart';
import 'cover_palette.dart';
import 'rich_text_view.dart';

/// Author details: photo (with credit), dates, biography and known works,
/// in the colours of the author's photo.
/// "Books in your library" is added with the library in Phase 4.
class AuthorScreen extends ConsumerWidget {
  const AuthorScreen({required this.authorKey, super.key});

  final String authorKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final author = ref.watch(authorDetailProvider(authorKey));
    // The author's photo sets the colours of the whole page, as a book's
    // cover does on its page; without one the app's colours stay.
    return CoverThemed(
      coverUrl: author.value?.photoUrl,
      child: Scaffold(
        appBar: AppBar(),
        body: RefreshEverything(
          reload: () => ref.read(authorDetailProvider(authorKey).future),
          child: author.when(
            data: (a) => _AuthorView(author: a),
            loading: () => const _AuthorSkeleton(),
            error: (error, _) => ErrorState(
              message: catalogErrorMessage(l10n, error),
              retryLabel: l10n.retry,
              onRetry: () => ref.invalidate(authorDetailProvider(authorKey)),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthorView extends ConsumerWidget {
  const _AuthorView({required this.author});

  final CatalogAuthor author;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final marks = watchLibraryMarks(ref, l10n);
    final covers = watchLibraryCovers(ref);
    final colors = context.chapterColors;
    final dates = switch ((author.birthDate, author.deathDate)) {
      (final String b, final String d) => l10n.authorBornDied(b, d),
      (final String b, null) => l10n.authorBorn(b),
      _ => null,
    };
    final initial = author.name.trim().isEmpty ? '?' : author.name.trim()[0].toUpperCase();

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: ChapterSpacing.gutter),
          sliver: SliverList.list(
            children: [
              Center(
                child: ExcludeSemantics(
                  child: CircleAvatar(
                    radius: 64,
                    backgroundColor: colors.accentSoft,
                    foregroundImage: author.photoUrl == null
                        ? null
                        : (ChapterImages.maybeOf(context) ?? CachedNetworkImageProvider.new)(
                            author.photoUrl!,
                          ),
                    // A photo that won't load leaves the initial, quietly.
                    onForegroundImageError: author.photoUrl == null ? null : (_, _) {},
                    child: Text(initial, style: context.textTheme.headlineLarge),
                  ),
                ),
              ),
              const SizedBox(height: ChapterSpacing.lg),
              Semantics(
                header: true,
                child: Text(
                  author.name,
                  textAlign: TextAlign.center,
                  style: context.textTheme.displayMedium,
                ),
              ),
              if (dates != null)
                Text(dates, textAlign: TextAlign.center, style: context.textTheme.bodySmall),
              if (author.photoUrl != null && author.photoCredit != null)
                Padding(
                  padding: const EdgeInsets.only(top: ChapterSpacing.xs),
                  child: Text(
                    l10n.authorPhotoCredit(author.photoCredit!),
                    textAlign: TextAlign.center,
                    style: context.textTheme.labelSmall,
                  ),
                ),
              const SizedBox(height: ChapterSpacing.lg),
              ChapterCard(
                child: author.bio != null && (author.bioRich?.isNotEmpty ?? false)
                    ? RichTextView(author.bioRich!)
                    : Text(
                        author.bio ?? l10n.authorNoBio,
                        style: author.bio == null
                            ? context.textTheme.bodyMedium?.copyWith(color: colors.inkMuted)
                            : context.textTheme.bodyLarge,
                      ),
              ),
              if (author.works.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: ChapterSpacing.xl, bottom: ChapterSpacing.md),
                  child: ChapterSectionHeader(title: l10n.authorWorks),
                ),
            ],
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            ChapterSpacing.gutter,
            0,
            ChapterSpacing.gutter,
            ChapterSpacing.xxxl,
          ),
          sliver: SliverList.separated(
            itemCount: author.works.length,
            separatorBuilder: (_, _) => const SizedBox(height: ChapterSpacing.md),
            itemBuilder: (context, i) {
              final w = author.works[i];
              return ChapterCard(
                padding: EdgeInsets.zero,
                child: BookListTile(
                  padding: const EdgeInsets.all(ChapterSpacing.lg),
                  data: BookCardData(
                    title: w.title,
                    coverUrl: coverOf(w, covers),
                    caption: w.firstPublishedYear?.toString(),
                    mark: marks[w.id]?.$1,
                    markLabel: marks[w.id]?.$2,
                  ),
                  onTap: () => context.push(AppRoutes.book(workKeyOf(w))),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The author page while it loads: photo, name, dates, bio, then their books.
class _AuthorSkeleton extends StatelessWidget {
  const _AuthorSkeleton();

  @override
  Widget build(BuildContext context) {
    final text = context.textTheme;
    return SkeletonScreen(
      label: AppLocalizations.of(context).loading,
      padding: const EdgeInsets.symmetric(horizontal: ChapterSpacing.gutter),
      children: [
        const Center(child: LoadingSkeleton(width: 128, height: 128, radius: 64)),
        const SizedBox(height: ChapterSpacing.lg),
        Center(child: SkeletonText(style: text.displayMedium, width: 220)),
        Center(child: SkeletonText(style: text.bodySmall, width: 120)),
        const SizedBox(height: ChapterSpacing.lg),
        ChapterCard(child: SkeletonText(style: text.bodyLarge, lines: 4)),
        const Padding(
          padding: EdgeInsets.only(top: ChapterSpacing.xl, bottom: ChapterSpacing.md),
          child: SkeletonSectionHeader(width: 120),
        ),
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(height: ChapterSpacing.md),
          const ChapterCard(
            padding: EdgeInsets.zero,
            child: SkeletonListTile(
              padding: EdgeInsets.all(ChapterSpacing.lg),
              author: false,
              meta: true,
            ),
          ),
        ],
      ],
    );
  }
}
