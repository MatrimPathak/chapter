import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode, visibleForTesting;

import '../domain/widget_snapshot.dart';
import 'widget_ports.dart';

/// Writes the widget snapshot when the reader's data changes (docs/10 §5.2).
///
/// Changes arrive in bursts (a sync pull, a session saving its progress), so
/// writes wait for [debounce] of quiet and are skipped when nothing a widget
/// shows has changed. Covers are saved before the snapshot that names them
/// and deleted once nothing names them. Writes run one at a time.
///
/// Widgets are a convenience: a failure here is logged in debug builds and
/// otherwise ignored, and never reaches the app.
class WidgetSnapshotPublisher {
  WidgetSnapshotPublisher({
    required WidgetSnapshotStore store,
    required CoverLoader covers,
    this.debounce = const Duration(milliseconds: 500),
  }) : _store = store,
       _covers = covers;

  final WidgetSnapshotStore _store;
  final CoverLoader _covers;
  final Duration debounce;

  Timer? _timer;
  (WidgetSnapshot, Map<String, String>)? _pending;
  String? _lastJson;
  Future<void> _queue = Future.value();
  bool _disposed = false;

  /// Covers that couldn't be fetched, not tried again until they're
  /// needed by a later write (so an offline start doesn't spin).
  final _failedCovers = <String>{};

  /// Queues [snapshot] to be written once changes settle. [coverUrls] maps
  /// cover keys to the URLs to fetch them from.
  void schedule(WidgetSnapshot snapshot, Map<String, String> coverUrls) {
    if (_disposed) return;
    _pending = (snapshot, coverUrls);
    _timer?.cancel();
    _timer = Timer(debounce, () => unawaited(flush()));
  }

  /// Writes the pending snapshot now.
  Future<void> flush() {
    _timer?.cancel();
    final pending = _pending;
    _pending = null;
    if (pending == null) return _queue;
    return _enqueue(() => _write(pending.$1, pending.$2));
  }

  /// Deletes the snapshot and every cover, dropping anything pending.
  Future<void> clear() {
    _timer?.cancel();
    _pending = null;
    return _enqueue(() async {
      if (_lastJson == _cleared) return;
      await _store.clear();
      await _store.refreshWidgets();
      _lastJson = _cleared;
      _failedCovers.clear();
    });
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
  }

  @visibleForTesting
  Future<void> get idle => _queue;

  static const _cleared = '<cleared>';

  Future<void> _enqueue(Future<void> Function() op) {
    final next = _queue.then((_) => op()).catchError((Object e) {
      if (kDebugMode) debugPrint('Home screen widget update failed: $e');
    });
    _queue = next;
    return next;
  }

  Future<void> _write(WidgetSnapshot snapshot, Map<String, String> coverUrls) async {
    final json = jsonEncode(snapshot.toJson());
    final needed = snapshot.coverKeys;
    final artNeeded = snapshot.artKeys;
    final saved = await _store.savedCovers();
    final savedArt = await _store.savedArt();
    final missing = needed.difference(saved);
    final missingArt = artNeeded.difference(savedArt);
    if (json == _lastJson &&
        missing.difference(_failedCovers).isEmpty &&
        missingArt.difference(_failedCovers).isEmpty) {
      return;
    }

    // Covers fetched in this write, so their art needn't fetch them again.
    final fetched = <String, Uint8List?>{};
    Future<Uint8List?> fetch(String key) async {
      if (fetched.containsKey(key)) return fetched[key];
      final url = coverUrls[key];
      return fetched[key] = url == null ? null : await _covers.load(url);
    }

    for (final key in missing) {
      final png = await fetch(key);
      if (png == null) {
        _failedCovers.add(key);
        continue;
      }
      _failedCovers.remove(key);
      await _store.saveCover(key, png);
    }
    for (final key in missingArt) {
      final png = await fetch(key);
      final art = png == null ? null : await _covers.art(png);
      if (art == null) {
        _failedCovers.add(key);
        continue;
      }
      await _store.saveArt(key, art);
    }
    for (final key in saved.difference(needed)) {
      await _store.removeCover(key);
    }
    for (final key in savedArt.difference(artNeeded)) {
      await _store.removeArt(key);
    }
    await _store.writeSnapshot(json);
    await _store.refreshWidgets();
    _lastJson = json;
  }
}
