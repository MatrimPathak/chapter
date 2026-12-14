import 'dart:typed_data';

/// Where the widget snapshot and its cover files live for the native widgets
/// (Android: `home_widget` storage; iOS: the App Group, from HW5).
abstract interface class WidgetSnapshotStore {
  Future<void> writeSnapshot(String json);

  /// Keys of the cover files saved so far.
  Future<Set<String>> savedCovers();

  Future<void> saveCover(String key, Uint8List png);

  Future<void> removeCover(String key);

  /// Keys whose [CoverArt] is saved.
  Future<Set<String>> savedArt();

  Future<void> saveArt(String key, CoverArt art);

  Future<void> removeArt(String key);

  /// Lets widget buttons act in place for [uid] (docs/10 §3.2): keeps the
  /// user's id where the background entry point can find their database
  /// (private storage, never in the snapshot the widgets draw) and registers
  /// that entry point. [clear] forgets the id.
  Future<void> enableActions(String uid);

  /// Deletes the snapshot and every cover (sign-out, account deletion), and
  /// the user id [enableActions] kept.
  Future<void> clear();

  /// Asks every placed widget to redraw from the stored snapshot.
  Future<void> refreshWidgets();
}

/// Fetches a cover and shrinks it to the size widgets draw it at.
abstract interface class CoverLoader {
  /// PNG bytes, or `null` when the cover can't be had (offline, gone, not
  /// an image). Never throws.
  Future<Uint8List?> load(String url);

  /// The cover's colours and blurred backdrop for the featured card, from
  /// the [cover] PNG [load] gave. `null` when they can't be made. Never throws.
  Future<CoverArt?> art(Uint8List cover);
}

/// What Home's featured card takes from its cover (`CoverThemed` with
/// `tinted`, and `_CoverBackdrop`), made ahead for the native widgets, which
/// can neither blur nor build a colour scheme themselves.
class CoverArt {
  const CoverArt({required this.backdrop, required this.colors});

  /// The cover blurred as the card's backdrop, PNG, small (the widget scales
  /// it up, which only blurs it more).
  final Uint8List backdrop;

  /// `{"light": {...}, "dark": {...}}`, each role to an ARGB colour
  /// (`widgetColors`).
  final Map<String, Object?> colors;
}

/// The links home screen widgets open Chapter with.
abstract interface class WidgetLinkSource {
  /// The link Chapter was launched with from a widget, if any.
  Future<Uri?> initialLink();

  /// Links tapped while Chapter is running.
  Stream<Uri?> get clicks;
}

/// For platforms without widgets yet, and tests.
class NoWidgetLinks implements WidgetLinkSource {
  const NoWidgetLinks();

  @override
  Future<Uri?> initialLink() async => null;

  @override
  Stream<Uri?> get clicks => const Stream.empty();
}
