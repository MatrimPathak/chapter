import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../integrations/presentation/integrations_providers.dart';
import '../../library/domain/library_repository.dart';
import '../../library/presentation/library_providers.dart';
import '../../library/presentation/library_sheets.dart';
import '../domain/bookstores.dart';
import 'wishlist_providers.dart';

/// The name of [country] in the reader's language where Flutter knows it,
/// else the code.
String countryName(AppLocalizations l10n, String? country) => switch (country) {
  'IN' => l10n.countryIndia,
  'US' => l10n.countryUnitedStates,
  'GB' => l10n.countryUnitedKingdom,
  'CA' => l10n.countryCanada,
  'AU' => l10n.countryAustralia,
  'DE' => l10n.countryGermany,
  null => l10n.countryElsewhere,
  _ => country,
};

/// Lists the stores for the reader's country, each opening its own search
/// for the book in the browser or the store's app.
Future<void> showBuySheet(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  List<String> authors = const [],
  String? isbn,
}) {
  final l10n = AppLocalizations.of(context);
  final query = bookstoreQuery(title: title, isbn: isbn, authors: authors);
  return showChapterSheet<void>(
    context: context,
    title: l10n.wishlistBuyTitle,
    builder: (sheetContext) => Consumer(
      builder: (context, ref, _) {
        final country = ref.watch(storeCountryProvider);
        final stores = bookstoresFor(country);
        return Column(
          key: const Key('buy-sheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              bookstoresByCountry.containsKey(country)
                  ? l10n.wishlistBuyStoresIn(countryName(l10n, country))
                  : l10n.wishlistBuyStoresAnywhere,
              style: context.textTheme.bodySmall,
            ),
            const SizedBox(height: ChapterSpacing.sm),
            for (final store in stores)
              ListTile(
                key: ValueKey('store-${store.id}'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.storefront_outlined),
                title: Text(store.name),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                onTap: () => unawaited(openExternal(context, ref, store.searchFor(query))),
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const Key('change-store-country'),
                icon: const Icon(Icons.public_rounded),
                label: Text(l10n.wishlistChangeCountry),
                onPressed: () => unawaited(showStoreCountryPicker(context, ref)),
              ),
            ),
          ],
        );
      },
    ),
  );
}

/// Picks the country whose stores Buy offers, or the phone's own region.
Future<void> showStoreCountryPicker(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final current = ref.read(preferencesProvider).value?.storeCountry;
  final region = ref.read(deviceRegionProvider);
  // '' means "follow the phone".
  final picked = await showChapterSheet<String>(
    context: context,
    title: l10n.wishlistStoreCountry,
    builder: (sheetContext) => RadioGroup<String>(
      groupValue: current ?? '',
      onChanged: (v) => Navigator.of(sheetContext).pop(v),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RadioListTile<String>(
            key: const Key('store-country-auto'),
            value: '',
            title: Text(l10n.wishlistCountryAuto(countryName(l10n, region))),
          ),
          for (final c in supportedStoreCountries)
            RadioListTile<String>(
              key: ValueKey('store-country-$c'),
              value: c,
              title: Text(countryName(l10n, c)),
            ),
        ],
      ),
    ),
  );
  if (picked == null) return;
  await ref.read(profileRepositoryProvider).setStoreCountry(picked.isEmpty ? null : picked);
}

/// On a book page: add to the wishlist, or, once there, Buy and I bought it.
class WishlistSection extends ConsumerWidget {
  const WishlistSection({required this.work, this.edition, this.besideAdd, super.key});

  final CatalogWork work;

  /// The edition on screen, whose ISBN the stores are searched for.
  final CatalogEdition? edition;

  /// Shown beside Add to wishlist, or under the wishlist card once added.
  final Widget? besideAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final wished = ref.watch(wishlistIdsProvider).contains(work.id);
    final inLibrary = ref.watch(libraryEntryProvider(work.id)).value != null;
    // Read lazily: the repository needs a signed-in user.
    LibraryRepository repo() => ref.read(libraryRepositoryProvider);

    // On the shelves: no wishlist or Buy, only what sits beside them.
    if (inLibrary) return besideAdd ?? const SizedBox.shrink();

    if (!wished) {
      final add = ChapterButton(
        key: const Key('wishlist-add'),
        label: l10n.wishlistAdd,
        expand: true,
        variant: ChapterButtonVariant.text,
        icon: const Icon(Icons.shopping_bag_outlined),
        onPressed: () async {
          await repo().addToWishlist(
            workId: work.id,
            book: bookSummaryOf(work, edition: edition),
          );
          if (context.mounted) _snack(context, l10n.wishlistAdded);
        },
      );
      if (besideAdd == null) return add;
      return Row(
        children: [
          Expanded(child: add),
          const SizedBox(width: ChapterSpacing.sm),
          Expanded(child: besideAdd!),
        ],
      );
    }

    Future<void> bought() async {
      await showAddToLibrarySheet(context, ref, work, editionId: edition?.id, owned: true);
      // Adding takes it off the wishlist; cancelling the sheet leaves it on.
      if (await repo().watchEntry(work.id).first == null) return;
      if (context.mounted) _snack(context, l10n.wishlistBought);
    }

    final card = ChapterCard(
      key: const Key('wishlist-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.shopping_bag_rounded, color: context.chapterColors.highlight),
              const SizedBox(width: ChapterSpacing.sm),
              Expanded(child: Text(l10n.wishlistLabel, style: context.textTheme.titleMedium)),
            ],
          ),
          const SizedBox(height: ChapterSpacing.sm),
          Row(
            children: [
              Expanded(
                child: ChapterButton(
                  key: const Key('wishlist-bought'),
                  label: l10n.wishlistIBoughtIt,
                  expand: true,
                  variant: ChapterButtonVariant.secondary,
                  icon: const Icon(Icons.check_rounded),
                  onPressed: () => unawaited(bought()),
                ),
              ),
              const SizedBox(width: ChapterSpacing.sm),
              Expanded(
                child: ChapterButton(
                  key: const Key('wishlist-remove'),
                  label: l10n.wishlistRemove,
                  expand: true,
                  variant: ChapterButtonVariant.text,
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                  onPressed: () => unawaited(repo().removeFromWishlist(work.id)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (besideAdd == null) return card;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        card,
        Center(child: besideAdd),
      ],
    );
  }
}

/// Opens the bookstores' searches for this book.
class BuyButton extends ConsumerWidget {
  const BuyButton({required this.work, this.edition, super.key});

  final CatalogWork work;
  final CatalogEdition? edition;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ChapterButton(
    key: const Key('book-buy'),
    label: AppLocalizations.of(context).wishlistBuy,
    expand: true,
    variant: ChapterButtonVariant.secondary,
    icon: const Icon(Icons.storefront_outlined),
    onPressed: () => unawaited(
      showBuySheet(
        context,
        ref,
        title: work.title,
        authors: [for (final a in work.authors) a.name],
        isbn: edition?.isbn13 ?? work.defaultEdition?.isbn13,
      ),
    ),
  );
}

void _snack(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
