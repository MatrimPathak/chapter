import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/chapter_theme.dart';
import '../tokens/chapter_tokens.dart';
import 'chapter_button.dart';

/// Calm, typographic empty state. No illustrations, by design (brief §18).
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    required this.body,
    super.key,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.extraActions = const [],
  });

  final String title;
  final String body;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Further choices below the main action.
  final List<Widget> extraActions;

  @override
  Widget build(BuildContext context) {
    final colors = context.chapterColors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(ChapterSpacing.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 32, color: colors.inkMuted),
                const SizedBox(height: ChapterSpacing.lg),
              ],
              Text(title, textAlign: TextAlign.center, style: context.textTheme.headlineMedium),
              const SizedBox(height: ChapterSpacing.sm),
              Text(
                body,
                textAlign: TextAlign.center,
                style: context.textTheme.bodyMedium?.copyWith(color: colors.inkMuted),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: ChapterSpacing.xl),
                ChapterButton(label: actionLabel!, onPressed: onAction),
              ],
              for (final action in extraActions) ...[
                const SizedBox(height: ChapterSpacing.sm),
                action,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Error state with an optional retry.
class ErrorState extends StatelessWidget {
  const ErrorState({required this.message, super.key, this.retryLabel, this.onRetry});

  final String message;
  final String? retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.chapterColors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(ChapterSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 32, color: colors.error),
            const SizedBox(height: ChapterSpacing.md),
            Text(message, textAlign: TextAlign.center, style: context.textTheme.bodyLarge),
            if (retryLabel != null && onRetry != null) ...[
              const SizedBox(height: ChapterSpacing.lg),
              ChapterButton(
                label: retryLabel!,
                onPressed: onRetry,
                variant: ChapterButtonVariant.secondary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Switches the skeleton pulse on or off app-wide. Tests turn it off so
/// `pumpAndSettle` never waits on a loading screen.
abstract final class ChapterSkeleton {
  static bool animate = true;
}

/// Gives the skeleton blocks below it one shared, gentle pulse, so a loading
/// screen breathes as a whole. Still when the reader has asked for less
/// motion (or [ChapterSkeleton.animate] is off).
class SkeletonPulse extends StatefulWidget {
  const SkeletonPulse({required this.child, super.key});

  final Widget child;

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = !ChapterSkeleton.animate || MediaQuery.disableAnimationsOf(context);
    if (still) {
      _controller
        ..stop()
        ..value = 1;
    } else if (!_controller.isAnimating) {
      unawaited(_controller.repeat(reverse: true));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _PulseScope(opacity: _controller.drive(Tween(begin: 0.55, end: 1)), child: widget.child);
}

class _PulseScope extends InheritedWidget {
  const _PulseScope({required this.opacity, required super.child});

  final Animation<double> opacity;

  @override
  bool updateShouldNotify(_PulseScope old) => old.opacity != opacity;
}

/// Placeholder block shown while content loads. Pulses with the nearest
/// [SkeletonPulse]; still without one.
class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({super.key, this.width, this.height = 16, this.radius = ChapterRadius.sm});

  /// A cover-shaped skeleton.
  const LoadingSkeleton.cover({super.key, required double this.width})
    : height = width / ChapterSizes.coverAspectRatio,
      radius = ChapterRadius.cover;

  /// A card-shaped skeleton.
  const LoadingSkeleton.card({super.key, this.height = 96})
    : width = null,
      radius = ChapterRadius.lg;

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final block = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.chapterColors.surfaceMuted,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
    final pulse = context.dependOnInheritedWidgetOfExactType<_PulseScope>();
    return ExcludeSemantics(
      child: pulse == null ? block : FadeTransition(opacity: pulse.opacity, child: block),
    );
  }
}

/// A book row while it loads: a small cover and two lines of text.
class SkeletonBookTile extends StatelessWidget {
  const SkeletonBookTile({super.key, this.coverWidth = 44});

  final double coverWidth;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      LoadingSkeleton.cover(width: coverWidth),
      const SizedBox(width: ChapterSpacing.md),
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FractionallySizedBox(widthFactor: 0.7, child: LoadingSkeleton()),
            SizedBox(height: ChapterSpacing.sm),
            FractionallySizedBox(widthFactor: 0.45, child: LoadingSkeleton(height: 12)),
          ],
        ),
      ),
    ],
  );
}

/// A list of [count] book rows while it loads.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 6});

  final int count;

  @override
  Widget build(BuildContext context) => SkeletonPulse(
    child: Column(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(height: ChapterSpacing.lg),
          const SkeletonBookTile(),
        ],
      ],
    ),
  );
}

/// A section of cards while it loads: an optional header bar and a row of
/// cards, the second peeking in like Home's swipeable rows.
class SkeletonCardRow extends StatelessWidget {
  const SkeletonCardRow({super.key, this.height = 96, this.header = true});

  final double height;
  final bool header;

  @override
  Widget build(BuildContext context) => SkeletonPulse(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (header) ...[
          const LoadingSkeleton(height: 20, width: 160),
          const SizedBox(height: ChapterSpacing.md),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth * 0.86;
            return SingleChildScrollView(
              // Wider than the screen on purpose, never scrolled: the
              // second card peeks in, as in the real row.
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              child: Row(
                children: [
                  SizedBox(
                    width: width,
                    child: LoadingSkeleton.card(height: height),
                  ),
                  const SizedBox(width: ChapterSpacing.md),
                  SizedBox(
                    width: width,
                    child: LoadingSkeleton.card(height: height),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    ),
  );
}

/// A sideways row of covers while it loads (Discover-style rows).
class SkeletonCoverRow extends StatelessWidget {
  const SkeletonCoverRow({super.key, this.coverWidth = 96, this.count = 4});

  final double coverWidth;
  final int count;

  @override
  Widget build(BuildContext context) => SkeletonPulse(
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: Row(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: ChapterSpacing.md),
            LoadingSkeleton.cover(width: coverWidth),
          ],
        ],
      ),
    ),
  );
}

/// A grid of covers while it loads.
class SkeletonCoverGrid extends StatelessWidget {
  const SkeletonCoverGrid({super.key, this.count = 6, this.columns = 3});

  final int count;
  final int columns;

  @override
  Widget build(BuildContext context) => SkeletonPulse(
    child: LayoutBuilder(
      builder: (context, constraints) {
        const gap = ChapterSpacing.md;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (var i = 0; i < count; i++) LoadingSkeleton.cover(width: width)],
        );
      },
    ),
  );
}

/// Full-area loading placeholder: skeleton book rows, announced to screen
/// readers as [label].
class LoadingState extends StatelessWidget {
  const LoadingState({required this.label, super.key, this.count = 6});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    liveRegion: true,
    child: SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(ChapterSpacing.gutter),
      child: SkeletonList(count: count),
    ),
  );
}
