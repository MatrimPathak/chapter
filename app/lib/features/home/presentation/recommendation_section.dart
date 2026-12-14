import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../library/presentation/library_providers.dart';
import '../../library/presentation/progress_format.dart';
import '../domain/recommendation.dart';
import 'home_book_card.dart';

/// Recommended for you: Want to Read books from the library, with why. One
/// card when there's one pick; otherwise a sideways row the reader swipes,
/// whose order changes each day.
class RecommendationSection extends StatelessWidget {
  const RecommendationSection({required this.recommendations, super.key});

  final List<Recommendation> recommendations;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cards = [for (final r in recommendations) _card(context, l10n, r)];
    return Column(
      key: const Key('recommended'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChapterSectionHeader(title: l10n.homeRecommended),
        HomeCardRow(key: const Key('recommended-row'), cards: cards),
      ],
    );
  }

  Widget _card(BuildContext context, AppLocalizations l10n, Recommendation r) {
    final book = r.entry.book;
    final reason = switch (r.reason) {
      RecommendationReason.author => l10n.homeRecommendedAuthor(r.basis),
      RecommendationReason.genre => l10n.homeRecommendedGenre(r.basis),
    };
    final author = book.authorLine;
    return HomeBookCard(
      key: ValueKey('recommended-${r.entry.workId}'),
      title: book.title,
      detail: author.isEmpty ? null : author,
      coverUrl: book.coverUrl,
      coverAuthor: book.authorNames.firstOrNull,
      note: reason,
      mark: libraryMarkOf(r.entry.status),
      markLabel: libraryMarkOf(r.entry.status) == null ? null : statusLabel(l10n, r.entry.status),
      onTap: () => unawaited(context.push(AppRoutes.book('id:${r.entry.workId}'))),
    );
  }
}
