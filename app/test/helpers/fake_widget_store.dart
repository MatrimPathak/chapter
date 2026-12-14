import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:chapter/features/home_widget/application/widget_ports.dart';

/// In-memory [WidgetSnapshotStore] that records what the widgets would see.
class FakeWidgetStore implements WidgetSnapshotStore {
  String? snapshotJson;
  final covers = <String, Uint8List>{};
  final art = <String, CoverArt>{};
  final log = <String>[];
  int refreshes = 0;

  /// The user id [enableActions] kept; `null` after [clear].
  String? actionsUser;
  int clears = 0;
  int writes = 0;

  Map<String, Object?>? get snapshot =>
      snapshotJson == null ? null : (jsonDecode(snapshotJson!) as Map).cast<String, Object?>();

  @override
  Future<void> writeSnapshot(String json) async {
    writes++;
    log.add('snapshot');
    snapshotJson = json;
  }

  @override
  Future<Set<String>> savedCovers() async => covers.keys.toSet();

  @override
  Future<void> saveCover(String key, Uint8List png) async {
    log.add('save $key');
    covers[key] = png;
  }

  @override
  Future<void> removeCover(String key) async {
    log.add('remove $key');
    covers.remove(key);
  }

  @override
  Future<Set<String>> savedArt() async => art.keys.toSet();

  @override
  Future<void> saveArt(String key, CoverArt value) async {
    log.add('art $key');
    art[key] = value;
  }

  @override
  Future<void> removeArt(String key) async {
    log.add('unart $key');
    art.remove(key);
  }

  @override
  Future<void> enableActions(String uid) async {
    actionsUser = uid;
  }

  @override
  Future<void> clear() async {
    actionsUser = null;
    clears++;
    log.add('clear');
    covers.clear();
    art.clear();
    snapshotJson = null;
  }

  @override
  Future<void> refreshWidgets() async => refreshes++;
}

/// [CoverLoader] that serves a few bytes per URL, or `null` for [failing];
/// art fails for the covers in [artFailing] (by their bytes' URL).
class FakeCoverLoader implements CoverLoader {
  final failing = <String>{};
  final artFailing = <String>{};
  final requested = <String>[];
  final artRequested = <String>[];

  @override
  Future<CoverArt?> art(Uint8List cover) async {
    final url = utf8.decode(cover);
    artRequested.add(url);
    if (artFailing.contains(url)) return null;
    return CoverArt(backdrop: cover, colors: {'from': url});
  }

  @override
  Future<Uint8List?> load(String url) async {
    requested.add(url);
    return failing.contains(url) ? null : Uint8List.fromList(utf8.encode(url));
  }
}

/// [WidgetLinkSource] driven by the test.
class FakeWidgetLinks implements WidgetLinkSource {
  FakeWidgetLinks({this.launch});

  final Uri? launch;
  final _clicks = StreamController<Uri?>.broadcast();

  void tap(Uri uri) => _clicks.add(uri);

  @override
  Future<Uri?> initialLink() async => launch;

  @override
  Stream<Uri?> get clicks => _clicks.stream;

  Future<void> dispose() => _clicks.close();
}
