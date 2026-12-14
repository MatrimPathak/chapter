import 'dart:ui' show ImageFilter;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/chapter_theme.dart';
import '../tokens/chapter_tokens.dart';
import 'badges.dart';
import 'book_cover.dart';
import 'chapter_button.dart';
import 'chapter_images.dart';
import 'chapter_progress.dart';
import 'chapter_surfaces.dart';

/// A book read, being read, or otherwise in the reader's library (want to
/// read, did not finish), shown as a badge on its cover.
enum BookMark { read, reading, inLibrary }

/// Presentation data for book cards. Feature code maps its models to this so
/// the design system stays independent of domain types.
@immutable
class BookCardData {
  const BookCardData({
    required this.title,
    this.author,
    this.coverUrl,
    this.progress,
    this.progressLabel,
    this.caption,
    this.isApproximate = false,
    this.mark,
    this.markLabel,
    this.seriesBadge,
    this.seriesLine,
    this.squareCover = false,
  });

  final String title;
  final String? author;
  final String? coverUrl;

  /// 0–1; `null` hides the progress bar.
  final double? progress;

  /// e.g. "p. 187 of 400 · 47%".
  final String? progressLabel;

  /// Secondary line, e.g. "Last read 2 days ago".
  final String? caption;
  final bool isApproximate;

  /// Badge on the cover; `null` for a book not in the library.
  final BookMark? mark;

  /// Spoken for [mark], e.g. "Read".
  final String? markLabel;

  /// Short series number on the cover corner, e.g. "#3"; `null` hides it.
  final String? seriesBadge;

  /// Series name and number under the title in lists, e.g. "Mistborn #3".
  final String? seriesLine;

  /// A square cover (an audiobook's) instead of a 2:3 one.
  final bool squareCover;
}

/// One edition's own progress on [ContinueReadingCard], e.g. a Kindle copy.
@immutable
class EditionProgressData {
  const EditionProgressData({
    required this.label,
    required this.fraction,
    required this.percentLabel,
    this.detail,
  });

  /// The edition's name, e.g. "Paperback".
  final String label;

  /// Its position against its length, e.g. "200/400" or "5h15m/10h30m".
  final String? detail;

  /// 0–1.
  final double fraction;

  /// e.g. "50%".
  final String percentLabel;
}

/// [cover] in a box as tall as a 2:3 cover, so a square one sits on the same
/// line as the portrait covers beside it and the text below lines up.
Widget _coverSlot(BookCardData data, double width, Widget cover) => data.squareCover
    ? SizedBox(
        width: width,
        height: width / ChapterSizes.coverAspectRatio,
        child: Align(alignment: Alignment.bottomCenter, child: cover),
      )
    : cover;

/// Cover-first card for grids.
/// Height for a sideways row of [BookGridCard]s, growing with the text size so
/// titles aren't cut off at large settings.
double bookRowHeight(BuildContext context, {double coverWidth = 104}) =>
    coverWidth * 1.5 + 20 + MediaQuery.textScalerOf(context).scale(60);

/// One option in a sideways row of books or editions, outlined when chosen.
class BookChoiceCard extends StatelessWidget {
  const BookChoiceCard({
    required this.selected,
    required this.onTap,
    required this.child,
    this.width = 100,
    super.key,
  });

  final bool selected;

  /// `null` when it's the only choice and can't be changed.
  final VoidCallback? onTap;
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Semantics(
      selected: selected,
      button: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: width,
          padding: const EdgeInsets.all(ChapterSpacing.xs),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ChapterSpacing.sm),
            border: Border.all(color: selected ? color : Colors.transparent, width: 2),
          ),
          child: child,
        ),
      ),
    );
  }
}

class BookGridCard extends StatelessWidget {
  const BookGridCard({required this.data, super.key, this.onTap, this.coverWidth = 104});

  final BookCardData data;
  final VoidCallback? onTap;
  final double coverWidth;

  @override
  Widget build(BuildContext context) {
    final progress = data.progress;
    return _Tappable(
      onTap: onTap,
      label: _semanticLabel(data),
      child: SizedBox(
        width: coverWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _coverSlot(
              data,
              coverWidth,
              MarkedCover(
                data: data,
                width: coverWidth,
                cover: BookCover(
                  title: data.title,
                  author: data.author,
                  imageUrl: data.coverUrl,
                  width: coverWidth,
                  square: data.squareCover,
                ),
              ),
            ),
            if (progress != null) ...[
              const SizedBox(height: ChapterSpacing.sm),
              ChapterProgressBar(fraction: progress, height: 3),
            ],
            const SizedBox(height: ChapterSpacing.sm),
            Text(
              data.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.titleSmall,
            ),
            if (data.author != null)
              Text(
                data.author!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}

/// Dense row for lists.
class BookListTile extends StatelessWidget {
  const BookListTile({
    required this.data,
    super.key,
    this.onTap,
    this.trailing,
    this.padding = const EdgeInsets.symmetric(
      horizontal: ChapterSpacing.gutter,
      vertical: ChapterSpacing.md,
    ),
  });

  final BookCardData data;
  final VoidCallback? onTap;
  final Widget? trailing;

  /// Inside a [ChapterCard], use the card's own padding.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final progress = data.progress;
    return _Tappable(
      onTap: onTap,
      label: _semanticLabel(data),
      child: Padding(
        padding: padding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MarkedCover(
              data: data,
              width: 52,
              cover: BookCover(
                title: data.title,
                author: data.author,
                imageUrl: data.coverUrl,
                width: 52,
                square: data.squareCover,
              ),
            ),
            const SizedBox(width: ChapterSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.titleLarge,
                  ),
                  if (data.author != null) Text(data.author!, style: context.textTheme.bodySmall),
                  if (data.seriesLine != null)
                    Text(
                      data.seriesLine!,
                      key: const Key('series-line'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.labelMedium?.copyWith(
                        color: context.chapterColors.inkMuted,
                      ),
                    ),
                  if (progress != null) ...[
                    const SizedBox(height: ChapterSpacing.sm),
                    ChapterProgressBar(fraction: progress, height: 3),
                  ],
                  if (data.progressLabel != null || data.caption != null) ...[
                    const SizedBox(height: ChapterSpacing.xs),
                    _MetaLine(data: data),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: ChapterSpacing.sm), trailing!],
          ],
        ),
      ),
    );
  }
}

/// Wide "Continue Reading" card: large cover, progress and a resume action.
class ContinueReadingCard extends StatelessWidget {
  const ContinueReadingCard({
    required this.data,
    required this.resumeLabel,
    super.key,
    this.onTap,
    this.onResume,
    this.secondaryLabel,
    this.onSecondary,
    this.blurredBackdrop = false,
    this.editions = const [],
    this.editionsTitle,
  });

  final BookCardData data;
  final String resumeLabel;

  /// Each edition read, under the overall bar (which shows the furthest).
  /// Empty hides the list.
  final List<EditionProgressData> editions;

  /// Heading over [editions], e.g. "Editions".
  final String? editionsTitle;
  final VoidCallback? onTap;
  final VoidCallback? onResume;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  /// Puts the book's own cover, blurred and washed with the surface colour,
  /// behind the card. Ignored when there is no cover.
  final bool blurredBackdrop;

  @override
  Widget build(BuildContext context) => blurredBackdrop
      ? CoverBackdrop(
          backdropKey: const Key('continue-reading-backdrop'),
          coverUrl: data.coverUrl,
          builder: _card,
        )
      : _card(context, backdrop: false);

  Widget _card(BuildContext context, {required bool backdrop}) {
    const coverWidth = 96.0;
    return ChapterCard(
      onTap: onTap,
      color: backdrop ? Colors.transparent : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Read and Update sit right under the cover, as wide as it.
          SizedBox(
            width: coverWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MarkedCover(
                  data: data,
                  width: coverWidth,
                  cover: BookCover(
                    title: data.title,
                    author: data.author,
                    imageUrl: data.coverUrl,
                    width: coverWidth,
                    square: data.squareCover,
                  ),
                ),
                const SizedBox(height: ChapterSpacing.md),
                _CompactButtons(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ChapterButton(
                        label: resumeLabel,
                        onPressed: onResume,
                        expand: true,
                        icon: const Icon(Icons.play_arrow_rounded),
                      ),
                      if (secondaryLabel != null) ...[
                        const SizedBox(height: ChapterSpacing.sm),
                        ChapterButton(
                          label: secondaryLabel!,
                          onPressed: onSecondary,
                          expand: true,
                          variant: ChapterButtonVariant.secondary,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: ChapterSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.headlineMedium,
                ),
                if (data.author != null) Text(data.author!, style: context.textTheme.bodySmall),
                const SizedBox(height: ChapterSpacing.lg),
                ChapterProgressBar(fraction: data.progress ?? 0),
                const SizedBox(height: ChapterSpacing.xs),
                _MetaLine(data: data),
                if (editions.isNotEmpty) ...[
                  const SizedBox(height: ChapterSpacing.md),
                  EditionProgressList(editions: editions, title: editionsTitle),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// [ContinueReadingCard] for the book already open: the same colours, blurred
/// cover and progress bar, without its buttons. Smaller, to leave room for
/// what the page is about.
class ReadingNowCard extends StatelessWidget {
  const ReadingNowCard({required this.data, super.key, this.onTap});

  static const double coverWidth = 64;

  final BookCardData data;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => CoverBackdrop(
    backdropKey: const Key('reading-now-backdrop'),
    coverUrl: data.coverUrl,
    builder: (context, {required backdrop}) => ChapterCard(
      onTap: onTap,
      color: backdrop ? Colors.transparent : null,
      child: Row(
        children: [
          BookCover(
            title: data.title,
            author: data.author,
            imageUrl: data.coverUrl,
            width: coverWidth,
            square: data.squareCover,
          ),
          const SizedBox(width: ChapterSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.headlineSmall,
                ),
                if (data.author != null) Text(data.author!, style: context.textTheme.bodySmall),
                const SizedBox(height: ChapterSpacing.md),
                ChapterProgressBar(fraction: data.progress ?? 0),
                const SizedBox(height: ChapterSpacing.xs),
                _MetaLine(data: data),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Puts a cover (a book's, or a track's artwork), blurred and washed with the
/// card colour, behind the card from [builder]. With no cover there is no
/// backdrop.
class CoverBackdrop extends StatelessWidget {
  const CoverBackdrop({
    required this.coverUrl,
    required this.builder,
    required this.backdropKey,
    super.key,
  });

  final String? coverUrl;

  /// Builds the card: see-through when `backdrop` is true.
  final Widget Function(BuildContext context, {required bool backdrop}) builder;

  /// On the backdrop, so it's found only when there is one.
  final Key backdropKey;

  @override
  Widget build(BuildContext context) {
    final url = coverUrl;
    if (url == null || url.isEmpty) return builder(context, backdrop: false);
    final colors = context.chapterColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      key: backdropKey,
      borderRadius: BorderRadius.circular(ChapterRadius.lg),
      child: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28, tileMode: TileMode.decal),
                child: switch (ChapterImages.maybeOf(context)) {
                  final swapped? => Image(
                    image: swapped(url),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                  null => CachedNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.cover,
                    fadeInDuration: ChapterMotion.fast,
                    errorWidget: (_, _, _) => const SizedBox.shrink(),
                  ),
                },
              ),
            ),
          ),
          // A wash of the card colour keeps every text and button readable
          // whatever the cover looks like.
          Positioned.fill(
            child: ColoredBox(
              color: (isDark ? colors.surface : colors.surfaceRaised).withValues(alpha: 0.72),
            ),
          ),
          builder(context, backdrop: true),
        ],
      ),
    );
  }
}

/// Narrower side padding for buttons in a cover-wide column.
class _CompactButtons extends StatelessWidget {
  const _CompactButtons({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const padding = EdgeInsets.symmetric(horizontal: ChapterSpacing.sm);
    return Theme(
      data: theme.copyWith(
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            padding: padding,
            minimumSize: const Size(0, ChapterSizes.minTouchTarget),
          ).merge(theme.filledButtonTheme.style),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            padding: padding,
            minimumSize: const Size(0, ChapterSizes.minTouchTarget),
          ).merge(theme.outlinedButtonTheme.style),
        ),
      ),
      child: child,
    );
  }
}

/// Each edition's own progress: name, position against its length, a thin
/// bar and the percent. Used on Continue reading and the book page.
class EditionProgressList extends StatelessWidget {
  const EditionProgressList({required this.editions, this.title, super.key});

  final List<EditionProgressData> editions;

  /// Heading, e.g. "Editions"; `null` for none.
  final String? title;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (title != null) Text(title!, style: context.textTheme.labelLarge),
      for (final e in editions) _EditionRow(edition: e),
    ],
  );
}

class _EditionRow extends StatelessWidget {
  const _EditionRow({required this.edition});

  final EditionProgressData edition;

  @override
  Widget build(BuildContext context) {
    final name = edition.detail == null ? edition.label : '${edition.label} (${edition.detail})';
    return Padding(
      padding: const EdgeInsets.only(top: ChapterSpacing.sm),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.bodySmall,
                  ),
                ),
                const SizedBox(width: ChapterSpacing.sm),
                Text(edition.percentLabel, style: context.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: ChapterSpacing.xxs),
            ExcludeSemantics(child: ChapterProgressBar(fraction: edition.fraction, height: 4)),
          ],
        ),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.data});

  final BookCardData data;

  @override
  Widget build(BuildContext context) {
    final parts = [?data.progressLabel, ?data.caption];
    return Wrap(
      spacing: ChapterSpacing.sm,
      runSpacing: ChapterSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(parts.join(' · '), style: context.textTheme.bodySmall),
        if (data.isApproximate) const ApproximateBadge(),
      ],
    );
  }
}

class _Tappable extends StatelessWidget {
  const _Tappable({required this.child, required this.label, this.onTap});

  final Widget child;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ChapterRadius.sm),
      child: child,
    ),
  );
}

String _semanticLabel(BookCardData d) => [
  d.title,
  if (d.author != null) 'by ${d.author}',
  if (d.seriesLine != null) d.seriesLine!,
  if (d.markLabel != null) d.markLabel!,
  if (d.progressLabel != null) d.progressLabel!,
  if (d.isApproximate) 'approximate',
].join(', ');

/// A cover with its [BookMark] badge in the top corner: a tick for read, an
/// open book for reading, a bookmark for any other book in the library.
class MarkedCover extends StatelessWidget {
  const MarkedCover({required this.data, required this.width, required this.cover, super.key});

  final BookCardData data;
  final double width;
  final Widget cover;

  @override
  Widget build(BuildContext context) {
    final mark = data.mark;
    final series = data.seriesBadge;
    if (mark == null && series == null) return cover;
    final scheme = Theme.of(context).colorScheme;
    final size = (width * 0.22).clamp(18.0, 26.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        cover,
        if (series != null)
          PositionedDirectional(
            bottom: 4,
            end: 4,
            child: ExcludeSemantics(
              child: Container(
                key: const Key('series-badge'),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: scheme.inverseSurface.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(ChapterRadius.sm),
                ),
                child: Text(
                  series,
                  style: TextStyle(
                    color: scheme.onInverseSurface,
                    fontSize: (width * 0.11).clamp(9.0, 12.0),
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
            ),
          ),
        if (mark != null) _markBadge(mark, scheme, size),
      ],
    );
  }

  Widget _markBadge(BookMark mark, ColorScheme scheme, double size) {
    final (icon, color) = switch (mark) {
      BookMark.read => (Icons.check_rounded, scheme.primary),
      BookMark.reading => (Icons.auto_stories_rounded, scheme.tertiary),
      BookMark.inLibrary => (Icons.bookmark_rounded, scheme.secondary),
    };
    return PositionedDirectional(
      top: 4,
      start: 4,
      child: ExcludeSemantics(
        child: Container(
          key: ValueKey('book-mark-${mark.name}'),
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: scheme.surface, width: 1.5),
          ),
          child: Icon(icon, size: size * 0.62, color: scheme.surface),
        ),
      ),
    );
  }
}
