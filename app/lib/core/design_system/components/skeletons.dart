import 'package:flutter/material.dart';

import '../theme/chapter_theme.dart';
import '../tokens/chapter_tokens.dart';
import 'book_card.dart' show ReadingNowCard, bookRowHeight;
import 'chapter_surfaces.dart';
import 'states.dart';

// Skeletons built from the same parts as the widgets they stand in for, so
// nothing moves when the content arrives: the same cards, padding and gaps,
// and text lines exactly as tall as the text, at the reader's text size.

/// The height of one line of [style], merged onto the surrounding text style
/// as [Text] does, at the reader's text size.
double skeletonLineHeight(BuildContext context, TextStyle? style) {
  final merged = DefaultTextStyle.of(context).style.merge(style);
  final painter = TextPainter(
    text: TextSpan(text: 'Ag', style: merged),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final height = painter.height;
  painter.dispose();
  return height;
}

/// Lines of text while they load: each exactly as tall as a line of [style],
/// with a bar where the words go. Give [width] for a fixed width, or
/// [widthFactor] for a share of the room; the last of several lines is
/// shorter, as a paragraph's is.
class SkeletonText extends StatelessWidget {
  const SkeletonText({
    super.key,
    this.style,
    this.width,
    this.widthFactor = 1,
    this.lines = 1,
    this.lastLineFactor = 0.6,
  });

  final TextStyle? style;
  final double? width;
  final double widthFactor;
  final int lines;
  final double lastLineFactor;

  @override
  Widget build(BuildContext context) {
    final lineHeight = skeletonLineHeight(context, style);
    final merged = DefaultTextStyle.of(context).style.merge(style);
    final glyphs = MediaQuery.textScalerOf(context).scale(merged.fontSize ?? 14);
    // The bar covers the letters, not the leading above and below them.
    final bar = (glyphs * 0.8).clamp(4.0, lineHeight);
    Widget line(double factor) => SizedBox(
      height: lineHeight,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: width == null
            ? FractionallySizedBox(
                widthFactor: factor,
                child: LoadingSkeleton(height: bar, radius: ChapterRadius.cover),
              )
            : LoadingSkeleton(width: width! * factor, height: bar, radius: ChapterRadius.cover),
      ),
    );
    if (lines == 1) return line(widthFactor);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < lines; i++)
          line(i == lines - 1 ? widthFactor * lastLineFactor : widthFactor),
      ],
    );
  }
}

/// A [ChapterSectionHeader] while it loads.
class SkeletonSectionHeader extends StatelessWidget {
  const SkeletonSectionHeader({super.key, this.width = 180, this.subtitle = false});

  final double width;
  final bool subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SkeletonText(style: context.textTheme.headlineMedium, width: width),
      if (subtitle) SkeletonText(style: context.textTheme.bodySmall, width: width * 1.3),
    ],
  );
}

/// A button while it loads: as tall as a [ChapterButton], with its corners.
class SkeletonButton extends StatelessWidget {
  const SkeletonButton({super.key, this.width});

  /// `null` fills the width, as `expand: true` does.
  final double? width;

  @override
  Widget build(BuildContext context) => LoadingSkeleton(
    width: width,
    // A button grows past its minimum with large text.
    height: skeletonLineHeight(
      context,
      context.textTheme.labelLarge,
    ).clamp(ChapterSizes.minTouchTarget, double.infinity),
    radius: ChapterRadius.md,
  );
}

/// A [ChapterTextField] while it loads, as tall as the real field.
class SkeletonTextField extends StatelessWidget {
  const SkeletonTextField({super.key});

  @override
  Widget build(BuildContext context) {
    final line = skeletonLineHeight(context, context.textTheme.bodyLarge);
    final height = (line + ChapterSpacing.md * 2).clamp(
      ChapterSizes.minTouchTarget,
      double.infinity,
    );
    return LoadingSkeleton(height: height, radius: ChapterRadius.md);
  }
}

/// A row of choice chips while it loads, each in its tap-target box.
class SkeletonChips extends StatelessWidget {
  const SkeletonChips({super.key, this.count = 4, this.width = 76});

  final int count;
  final double width;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: ChapterSpacing.sm,
    runSpacing: ChapterSpacing.sm,
    children: [
      for (var i = 0; i < count; i++)
        SizedBox(
          height: ChapterSizes.minTouchTarget,
          child: Center(child: SkeletonPill(width: width, height: 32)),
        ),
    ],
  );
}

/// A [ChapterPill] or chip while it loads.
class SkeletonPill extends StatelessWidget {
  const SkeletonPill({super.key, this.width = 72, this.height});

  final double width;

  /// Defaults to a [ChapterPill]'s height.
  final double? height;

  @override
  Widget build(BuildContext context) => LoadingSkeleton(
    width: width,
    height:
        height ??
        skeletonLineHeight(context, context.textTheme.labelMedium) + ChapterSpacing.xs * 2,
    radius: ChapterRadius.pill,
  );
}

/// A [BookGridCard] while it loads: cover, title and author.
class SkeletonGridCard extends StatelessWidget {
  const SkeletonGridCard({
    super.key,
    this.coverWidth = 104,
    this.progress = false,
    this.author = true,
  });

  final double coverWidth;

  /// Leaves room for the author line.
  final bool author;

  /// Leaves room for the thin progress bar under the cover.
  final bool progress;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: coverWidth,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        LoadingSkeleton.cover(width: coverWidth),
        if (progress) ...[
          const SizedBox(height: ChapterSpacing.sm),
          const LoadingSkeleton(height: 3, radius: ChapterRadius.pill),
        ],
        const SizedBox(height: ChapterSpacing.sm),
        SkeletonText(style: context.textTheme.titleSmall, widthFactor: 0.9),
        if (author) SkeletonText(style: context.textTheme.bodySmall, widthFactor: 0.6),
      ],
    ),
  );
}

/// A sideways row of [BookGridCard]s while it loads, as tall as the real row.
class SkeletonGridRow extends StatelessWidget {
  const SkeletonGridRow({
    super.key,
    this.coverWidth = 104,
    this.count = 4,
    this.gap = ChapterSpacing.lg,
    this.progress = false,
    this.padding = EdgeInsets.zero,
  });

  final double coverWidth;
  final int count;
  final double gap;
  final bool progress;

  /// Inside the row, as a sideways list's own padding is.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: bookRowHeight(context, coverWidth: coverWidth),
    child: SingleChildScrollView(
      // Wider than the screen on purpose, never scrolled: the last card is
      // cut by the edge, as in the real row.
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) SizedBox(width: gap),
            SkeletonGridCard(coverWidth: coverWidth, progress: progress),
          ],
        ],
      ),
    ),
  );
}

/// A [BookListTile] while it loads: a 52 wide cover, the title and author.
class SkeletonListTile extends StatelessWidget {
  const SkeletonListTile({
    super.key,
    this.padding = const EdgeInsets.symmetric(
      horizontal: ChapterSpacing.gutter,
      vertical: ChapterSpacing.md,
    ),
    this.author = true,
    this.progress = false,
    this.meta = false,
    this.trailing,
  });

  final EdgeInsetsGeometry padding;

  /// Leaves room for the author line.
  final bool author;

  /// Leaves room for the thin progress bar.
  final bool progress;

  /// Leaves room for the progress or caption line.
  final bool meta;

  /// Stands in for the tile's trailing widget.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LoadingSkeleton.cover(width: 52),
        const SizedBox(width: ChapterSpacing.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonText(style: context.textTheme.titleLarge, widthFactor: 0.75),
              if (author) SkeletonText(style: context.textTheme.bodySmall, widthFactor: 0.45),
              if (progress) ...[
                const SizedBox(height: ChapterSpacing.sm),
                const LoadingSkeleton(height: 3, radius: ChapterRadius.pill),
              ],
              if (meta) ...[
                const SizedBox(height: ChapterSpacing.xs),
                SkeletonText(style: context.textTheme.bodySmall, widthFactor: 0.55),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: ChapterSpacing.sm), trailing!],
      ],
    ),
  );
}

/// A column of [SkeletonListTile]s, the default for a list of books.
class SkeletonListTiles extends StatelessWidget {
  const SkeletonListTiles({super.key, this.count = 6, this.progress = false, this.meta = false});

  final int count;
  final bool progress;
  final bool meta;

  @override
  Widget build(BuildContext context) => Column(
    children: [for (var i = 0; i < count; i++) SkeletonListTile(progress: progress, meta: meta)],
  );
}

/// A [ListTile] with a title and subtitle while it loads.
class SkeletonListRow extends StatelessWidget {
  const SkeletonListRow({
    super.key,
    this.leading = false,
    this.subtitle = true,
    this.trailing = false,
    this.titleFactor = 0.6,
    this.horizontalPadding = ChapterSpacing.lg,
  });

  /// A ListTile's side padding; 0 for `contentPadding: EdgeInsets.zero`.
  final double horizontalPadding;

  /// Leaves room for a leading icon.
  final bool leading;
  final bool subtitle;

  /// Leaves room for a trailing control, such as a switch.
  final bool trailing;
  final double titleFactor;

  @override
  Widget build(BuildContext context) => Padding(
    // A ListTile's own padding and minimum height.
    padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: ChapterSpacing.sm),
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: subtitle ? 56 : 40),
      child: Row(
        children: [
          if (leading) ...[
            const LoadingSkeleton(width: 24, height: 24),
            const SizedBox(width: ChapterSpacing.lg),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonText(style: context.textTheme.bodyLarge, widthFactor: titleFactor),
                if (subtitle)
                  SkeletonText(style: context.textTheme.bodyMedium, widthFactor: titleFactor * 1.3),
              ],
            ),
          ),
          if (trailing) ...[
            const SizedBox(width: ChapterSpacing.lg),
            const LoadingSkeleton(width: 52, height: 32, radius: ChapterRadius.pill),
          ],
        ],
      ),
    ),
  );
}

/// [ContinueReadingCard] while it loads: the cover with Read and Update under
/// it, then the title, author, bar and progress line.
class SkeletonContinueReadingCard extends StatelessWidget {
  const SkeletonContinueReadingCard({super.key});

  @override
  Widget build(BuildContext context) {
    const coverWidth = 96.0;
    final text = context.textTheme;
    return ChapterCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            width: coverWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LoadingSkeleton.cover(width: coverWidth),
                SizedBox(height: ChapterSpacing.md),
                SkeletonButton(),
                SizedBox(height: ChapterSpacing.sm),
                SkeletonButton(),
              ],
            ),
          ),
          const SizedBox(width: ChapterSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonText(style: text.headlineMedium, widthFactor: 0.85),
                SkeletonText(style: text.bodySmall, widthFactor: 0.5),
                const SizedBox(height: ChapterSpacing.lg),
                const LoadingSkeleton(height: 6, radius: ChapterRadius.pill),
                const SizedBox(height: ChapterSpacing.xs),
                SkeletonText(style: text.bodySmall, widthFactor: 0.65),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// [ReadingNowCard] while the book loads.
class SkeletonReadingNowCard extends StatelessWidget {
  const SkeletonReadingNowCard({super.key});

  @override
  Widget build(BuildContext context) {
    final text = context.textTheme;
    return ChapterCard(
      child: Row(
        children: [
          const LoadingSkeleton.cover(width: ReadingNowCard.coverWidth),
          const SizedBox(width: ChapterSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonText(style: text.headlineSmall, widthFactor: 0.7),
                SkeletonText(style: text.bodySmall, widthFactor: 0.4),
                const SizedBox(height: ChapterSpacing.md),
                const LoadingSkeleton(height: 6, radius: ChapterRadius.pill),
                const SizedBox(height: ChapterSpacing.xs),
                SkeletonText(style: text.bodySmall, widthFactor: 0.6),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A Home suggestion card (Continue your series, Recommended for you) while it
/// loads: a 64 wide cover, the title, a detail line and the note.
class SkeletonHomeBookCard extends StatelessWidget {
  const SkeletonHomeBookCard({super.key});

  @override
  Widget build(BuildContext context) {
    final text = context.textTheme;
    return ChapterCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LoadingSkeleton.cover(width: 64),
          const SizedBox(width: ChapterSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonText(style: text.titleLarge, widthFactor: 0.8),
                SkeletonText(style: text.bodySmall, widthFactor: 0.55),
                const SizedBox(height: ChapterSpacing.sm),
                SkeletonText(style: text.bodySmall, widthFactor: 0.7),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Home's sideways row of cards while it loads: [card] [count] times, each
/// 86 % of the width, the second peeking in.
class SkeletonCardRowOf extends StatelessWidget {
  const SkeletonCardRowOf({required this.card, super.key, this.count = 2});

  final Widget card;
  final int count;

  @override
  Widget build(BuildContext context) {
    if (count == 1) return card;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth * 0.86;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          physics: const NeverScrollableScrollPhysics(),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < count; i++) ...[
                  if (i > 0) const SizedBox(width: ChapterSpacing.md),
                  SizedBox(width: width, child: card),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A form while what it edits loads: its fields, then Save.
class SkeletonForm extends StatelessWidget {
  const SkeletonForm({required this.label, super.key, this.fields = 6});

  final String label;
  final int fields;

  @override
  Widget build(BuildContext context) => SkeletonScreen(
    label: label,
    children: [
      for (var i = 0; i < fields; i++) ...[
        const SkeletonTextField(),
        const SizedBox(height: ChapterSpacing.md),
      ],
      const SizedBox(height: ChapterSpacing.sm),
      const SkeletonButton(),
    ],
  );
}

/// A whole screen's skeleton: pulses as one and is announced to screen
/// readers as [label].
class SkeletonScreen extends StatelessWidget {
  const SkeletonScreen({
    required this.label,
    required this.children,
    super.key,
    this.padding = const EdgeInsets.all(ChapterSpacing.gutter),
  });

  final String label;
  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    liveRegion: true,
    child: SkeletonPulse(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    ),
  );
}
