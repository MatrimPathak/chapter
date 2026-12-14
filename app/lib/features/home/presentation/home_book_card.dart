import 'package:flutter/material.dart';

import '../../../core/design_system/design_system.dart';

/// A book suggested on Home (Continue your series, Recommended for you): a
/// small cover, the title, a detail line and a coloured note saying why.
class HomeBookCard extends StatelessWidget {
  const HomeBookCard({
    required this.title,
    required this.note,
    super.key,
    this.detail,
    this.coverUrl,
    this.coverAuthor,
    this.noteIcon,
    this.mark,
    this.markLabel,
    this.onTap,
  });

  final String title;

  /// Author, or the book's place in its series.
  final String? detail;
  final String? coverUrl;

  /// For the monogram cover when there's no artwork.
  final String? coverAuthor;

  /// Why it's here, in the highlight colour.
  final String note;
  final IconData? noteIcon;

  /// Badge on the cover for a book in the library; `null` for none.
  final BookMark? mark;

  /// Spoken for [mark], e.g. "Want to read".
  final String? markLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final noteStyle = context.textTheme.bodySmall?.copyWith(color: context.chapterColors.highlight);
    return ChapterCard(
      onTap: onTap,
      child: Semantics(
        label: [title, ?detail, ?markLabel, note].join('. '),
        excludeSemantics: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MarkedCover(
              data: BookCardData(title: title, mark: mark),
              width: 64,
              cover: BookCover(title: title, author: coverAuthor, imageUrl: coverUrl, width: 64),
            ),
            const SizedBox(width: ChapterSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.titleLarge,
                  ),
                  if (detail != null) Text(detail!, style: context.textTheme.bodySmall),
                  const SizedBox(height: ChapterSpacing.sm),
                  Row(
                    children: [
                      if (noteIcon != null) ...[
                        Icon(noteIcon, size: 16, color: noteStyle?.color),
                        const SizedBox(width: ChapterSpacing.xs),
                      ],
                      Flexible(child: Text(note, style: noteStyle)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Home's suggestion cards: one card on its own, otherwise a sideways row the
/// reader swipes, with the next card peeking in so it's clear there's more.
class HomeCardRow extends StatelessWidget {
  const HomeCardRow({required this.cards, super.key});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    if (cards.length == 1) return cards.single;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth * 0.86;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  if (i > 0) const SizedBox(width: ChapterSpacing.md),
                  SizedBox(width: width, child: cards[i]),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
