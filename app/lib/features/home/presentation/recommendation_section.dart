import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/recommendation.dart';
import 'home_book_card.dart';

/// Recommended for you: one Want to Read book from the library, with why.
class RecommendationSection extends StatelessWidget {
  const RecommendationSection({required this.recommendation, super.key});

  final Recommendation recommendation;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final book = recommendation.entry.book;
    final reason = switch (recommendation.reason) {
      RecommendationReason.author => l10n.homeRecommendedAuthor(recommendation.basis),
      RecommendationReason.genre => l10n.homeRecommendedGenre(recommendation.basis),
    };
    final author = book.authorLine;
    return Column(
      key: const Key('recommended'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChapterSectionHeader(title: l10n.homeRecommended),
        HomeBookCard(
          title: book.title,
          detail: author.isEmpty ? null : author,
          coverUrl: book.coverUrl,
          coverAuthor: book.authorNames.firstOrNull,
          note: reason,
          onTap: () => unawaited(context.push(AppRoutes.book('id:${recommendation.entry.workId}'))),
        ),
      ],
    );
  }
}
