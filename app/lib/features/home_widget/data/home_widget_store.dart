import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart'
    show Brightness, ColorScheme, DynamicSchemeVariant, MemoryImage;
import 'package:home_widget/home_widget.dart';

import '../application/widget_colors.dart';
import '../application/widget_ports.dart';
import 'widget_background.dart';

/// Storage keys shared with the native widgets. Keep in step with the
/// Android and iOS widget code (docs/10 §5.1).
abstract final class WidgetStorageKeys {
  /// The snapshot JSON (`WidgetSnapshot.toJson`).
  static const snapshot = 'chapter_snapshot';

  /// JSON list of the cover keys saved so far. Each cover's own key holds
  /// the absolute path of its PNG file.
  static const covers = 'chapter_covers';

  /// JSON list of the cover keys whose art is saved.
  static const art = 'chapter_art';

  /// The blurred backdrop file's path for cover [key].
  static String backdrop(String key) => 'backdrop_$key';

  /// The colours JSON (`CoverArt.colors`) for cover [key].
  static String colors(String key) => 'colors_$key';

  /// The signed-in user's id, for widget actions to open their database
  /// (docs/10 §3.2). Native widgets never read it.
  static const user = 'chapter_actions_user';
}

/// [WidgetSnapshotStore] over `home_widget`: shared preferences and files in
/// app storage on Android (the App Group on iOS once HW5 sets it up).
class HomeWidgetSnapshotStore implements WidgetSnapshotStore {
  const HomeWidgetSnapshotStore();

  /// The widgets' `AppWidgetProvider` classes, refreshed after each write.
  static const androidProviders = [
    'com.chapterreads.chapter.widget.ContinueReadingWidget',
    'com.chapterreads.chapter.widget.HomeCardWidget',
    'com.chapterreads.chapter.widget.ShelfWidget',
    'com.chapterreads.chapter.widget.GoalWidget',
    'com.chapterreads.chapter.widget.GoalsWidget',
  ];

  @override
  Future<void> writeSnapshot(String json) =>
      HomeWidget.saveWidgetData<String>(WidgetStorageKeys.snapshot, json);

  @override
  Future<Set<String>> savedCovers() => _keys(WidgetStorageKeys.covers);

  @override
  Future<void> saveCover(String key, Uint8List png) async {
    await HomeWidget.saveFile(key, png, extension: 'png');
    await _setKeys(WidgetStorageKeys.covers, (await savedCovers())..add(key));
  }

  @override
  Future<void> removeCover(String key) async {
    // A null value deletes the file the key points to.
    await HomeWidget.saveWidgetData<String>(key, null);
    await _setKeys(WidgetStorageKeys.covers, (await savedCovers())..remove(key));
  }

  @override
  Future<Set<String>> savedArt() => _keys(WidgetStorageKeys.art);

  @override
  Future<void> saveArt(String key, CoverArt art) async {
    await HomeWidget.saveFile(WidgetStorageKeys.backdrop(key), art.backdrop, extension: 'png');
    await HomeWidget.saveWidgetData<String>(WidgetStorageKeys.colors(key), jsonEncode(art.colors));
    await _setKeys(WidgetStorageKeys.art, (await savedArt())..add(key));
  }

  @override
  Future<void> removeArt(String key) async {
    await HomeWidget.saveWidgetData<String>(WidgetStorageKeys.backdrop(key), null);
    await HomeWidget.saveWidgetData<String>(WidgetStorageKeys.colors(key), null);
    await _setKeys(WidgetStorageKeys.art, (await savedArt())..remove(key));
  }

  @override
  Future<void> enableActions(String uid) async {
    await HomeWidget.saveWidgetData<String>(WidgetStorageKeys.user, uid);
    await HomeWidget.registerInteractivityCallback(widgetActionCallback);
  }

  @override
  Future<void> clear() async {
    // First, so no widget action can open the database while the rest goes.
    await HomeWidget.saveWidgetData<String>(WidgetStorageKeys.user, null);
    for (final key in await savedCovers()) {
      await HomeWidget.saveWidgetData<String>(key, null);
    }
    for (final key in await savedArt()) {
      await HomeWidget.saveWidgetData<String>(WidgetStorageKeys.backdrop(key), null);
      await HomeWidget.saveWidgetData<String>(WidgetStorageKeys.colors(key), null);
    }
    await HomeWidget.saveWidgetData<String>(WidgetStorageKeys.art, null);
    await HomeWidget.saveWidgetData<String>(WidgetStorageKeys.covers, null);
    await HomeWidget.saveWidgetData<String>(WidgetStorageKeys.snapshot, null);
  }

  @override
  Future<void> refreshWidgets() async {
    for (final name in androidProviders) {
      await HomeWidget.updateWidget(qualifiedAndroidName: name);
    }
  }

  Future<Set<String>> _keys(String listKey) async {
    final raw = await HomeWidget.getWidgetData<String>(listKey);
    if (raw == null) return {};
    try {
      return {for (final k in jsonDecode(raw) as List) k as String};
    } on Object {
      return {}; // unreadable list: the files get saved again
    }
  }

  Future<void> _setKeys(String listKey, Set<String> keys) =>
      HomeWidget.saveWidgetData<String>(listKey, jsonEncode(keys.toList()..sort()));
}

/// [CoverLoader] over HTTP: fetches a cover and shrinks it to [height]
/// pixels tall (about twice the tallest widget cover), keeping its shape.
class HttpCoverLoader implements CoverLoader {
  const HttpCoverLoader({this.height = 450});

  final int height;

  static const _timeout = Duration(seconds: 15);
  static const _maxBytes = 8 * 1024 * 1024;

  @override
  Future<Uint8List?> load(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) return null;
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final response = await (await client.getUrl(uri)).close().timeout(_timeout);
      if (response.statusCode != HttpStatus.ok) return null;
      final builder = BytesBuilder(copy: false);
      await for (final chunk in response.timeout(_timeout)) {
        builder.add(chunk);
        if (builder.length > _maxBytes) return null;
      }
      return await _shrink(builder.takeBytes());
    } on Object {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// The backdrop is drawn this many pixels wide; the card is about 360 dp,
  /// so the widget scales it up about four times.
  static const _backdropWidth = 96;

  /// `_CoverBackdrop` blurs by 28 logical pixels across the card's width:
  /// the same blur at the backdrop's own size.
  static const _blurSigma = 28 * _backdropWidth / 360;

  @override
  Future<CoverArt?> art(Uint8List cover) async {
    try {
      final image = MemoryImage(cover);
      final schemes = await Future.wait([
        for (final b in [Brightness.light, Brightness.dark])
          ColorScheme.fromImageProvider(
            provider: image,
            brightness: b,
            // As `loadCoverScheme`: close to the cover's own colour.
            dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
          ),
      ]);
      final backdrop = await _blur(cover);
      if (backdrop == null) return null;
      return CoverArt(
        backdrop: backdrop,
        colors: coverWidgetColors(light: schemes[0], dark: schemes[1]),
      );
    } on Object {
      return null;
    }
  }

  /// [cover] blurred as `_CoverBackdrop` does (decal edges, which fade out).
  Future<Uint8List?> _blur(Uint8List cover) async {
    final codec = await ui.instantiateImageCodec(cover, targetWidth: _backdropWidth);
    try {
      final frame = await codec.getNextFrame();
      final source = frame.image;
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawImage(
        source,
        ui.Offset.zero,
        ui.Paint()
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: _blurSigma,
            sigmaY: _blurSigma,
            tileMode: ui.TileMode.decal,
          ),
      );
      final blurred = await recorder.endRecording().toImage(source.width, source.height);
      final data = await blurred.toByteData(format: ui.ImageByteFormat.png);
      source.dispose();
      blurred.dispose();
      return data?.buffer.asUint8List();
    } finally {
      codec.dispose();
    }
  }

  Future<Uint8List?> _shrink(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes, targetHeight: height);
    try {
      final frame = await codec.getNextFrame();
      final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      return data?.buffer.asUint8List();
    } finally {
      codec.dispose();
    }
  }
}

/// [WidgetLinkSource] over `home_widget`'s launch and click links.
class HomeWidgetLinkSource implements WidgetLinkSource {
  const HomeWidgetLinkSource();

  @override
  Future<Uri?> initialLink() async {
    try {
      return await HomeWidget.initiallyLaunchedFromHomeWidget();
    } on Object {
      return null;
    }
  }

  @override
  Stream<Uri?> get clicks => HomeWidget.widgetClicked.handleError((Object _) {});
}
