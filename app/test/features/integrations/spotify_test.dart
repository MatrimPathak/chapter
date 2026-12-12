import 'package:chapter/app/providers.dart';
import 'package:chapter/core/design_system/design_system.dart';
import 'package:chapter/features/catalog/data/catalog_remote.dart';
import 'package:chapter/features/catalog/presentation/cover_palette.dart';
import 'package:chapter/features/integrations/data/platform_ports.dart';
import 'package:chapter/features/integrations/data/spotify_remote.dart';
import 'package:chapter/features/integrations/domain/integration.dart';
import 'package:chapter/features/integrations/domain/spotify.dart';
import 'package:chapter/features/integrations/presentation/integrations_providers.dart';
import 'package:chapter/features/integrations/presentation/spotify_widgets.dart';
import 'package:chapter/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_app.dart' show blankPng;

const _track = SpotifyTrack(
  title: 'Gymnopédie No.1',
  artists: ['Erik Satie'],
  isPlaying: true,
  url: 'https://open.spotify.com/track/1',
);

class _FakeRemote implements SpotifyRemote {
  SpotifyStatus current = const SpotifyStatus(SpotifyLinkState.unlinked);
  Object? statusError;
  SpotifyTrack? track = _track;
  bool otherPlaying = false;
  SpotifyFailure? nowPlayingFailure;
  SpotifyFailure? commandFailure;
  Object? beginLinkError;
  List<SpotifyPlaylist> lists = const [SpotifyPlaylist(id: 'abc123defg', name: 'Focus')];

  int statusCalls = 0;
  int nowPlayingCalls = 0;
  int beginLinkCalls = 0;
  int disconnectCalls = 0;
  int pauseCalls = 0;
  final played = <String?>[];

  Duration statusDelay = Duration.zero;

  /// How long Play and Pause take to answer, as the callable and Spotify do.
  Duration commandDelay = Duration.zero;
  final commands = <String>[];

  @override
  Future<SpotifyStatus> status() async {
    statusCalls++;
    if (statusDelay > Duration.zero) await Future<void>.delayed(statusDelay);
    final error = statusError;
    if (error != null) throw error;
    return current;
  }

  @override
  Future<Uri> beginLink() async {
    beginLinkCalls++;
    final error = beginLinkError;
    if (error != null) throw error;
    return Uri.parse('https://accounts.spotify.com/authorize?x=1');
  }

  @override
  Future<void> disconnect() async {
    disconnectCalls++;
    current = const SpotifyStatus(SpotifyLinkState.unlinked);
  }

  @override
  Future<SpotifyNowPlaying> nowPlaying() async {
    nowPlayingCalls++;
    final failure = nowPlayingFailure;
    if (failure != null) throw SpotifyException(failure);
    return SpotifyNowPlaying(track: track, isPlaying: track?.isPlaying ?? otherPlaying);
  }

  @override
  Future<List<SpotifyPlaylist>> playlists() async => lists;

  Future<void> _command(String name) async {
    commands.add(name);
    if (commandDelay > Duration.zero) await Future<void>.delayed(commandDelay);
    final failure = commandFailure;
    if (failure != null) throw SpotifyException(failure);
  }

  @override
  Future<void> play({String? playlistId}) async {
    await _command('play');
    played.add(playlistId);
  }

  @override
  Future<void> pause() async {
    await _command('pause');
    pauseCalls++;
  }

  @override
  Future<void> next() => _command('next');

  @override
  Future<void> previous() => _command('previous');

  final seeks = <Duration>[];

  @override
  Future<void> seek(Duration position) async {
    await _command('seek');
    seeks.add(position);
  }
}

class _FakeOpener implements LinkOpener {
  final opened = <Uri>[];
  bool result = true;

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return result;
  }
}

class _FakeCatalogRemote implements CatalogRemote {
  Map<String, dynamic> response = const {};
  Object? error;
  String? name;
  Map<String, Object?>? data;

  @override
  Future<Map<String, dynamic>> call(String name, Map<String, Object?> data) async {
    this.name = name;
    this.data = data;
    final e = error;
    if (e != null) throw e;
    return response;
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required _FakeRemote remote,
  _FakeOpener? opener,
  String? uid = 'u1',
  CoverSchemeLoader? artworkLoader,
}) async {
  await tester.pumpWidget(
    // No network in tests: artwork is a blank picture.
    ChapterImages(
      imageFor: (_) => MemoryImage(blankPng),
      child: ProviderScope(
        overrides: [
          spotifyRemoteProvider.overrideWithValue(remote),
          linkOpenerProvider.overrideWithValue(opener ?? _FakeOpener()),
          currentUserIdProvider.overrideWithValue(uid),
          coverSchemeLoaderProvider.overrideWithValue(artworkLoader ?? (_, _) async => null),
        ],
        child: MaterialApp(
          theme: ChapterTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: Center(child: child)),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void _setLifecycle(WidgetTester tester, List<AppLifecycleState> states) {
  for (final state in states) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

const _hide = [AppLifecycleState.inactive, AppLifecycleState.hidden];
const _show = [AppLifecycleState.inactive, AppLifecycleState.resumed];

/// Removes the widget so its timers end before the test does.
Future<void> _finish(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  const linked = SpotifyStatus(SpotifyLinkState.linked, displayName: 'Ada');

  group('Spotify app links', () {
    String? app(String web) => ExternalLinks.spotifyAppUri(Uri.parse(web))?.toString();

    test('web links become the app\'s own links', () {
      expect(app('https://open.spotify.com'), 'spotify:');
      expect(app('https://open.spotify.com/playlist/abc123'), 'spotify:playlist:abc123');
      expect(app('https://open.spotify.com/track/xyz'), 'spotify:track:xyz');
      expect(
        app('https://open.spotify.com/search/music%20for%20reading/playlists'),
        'spotify:search:music%20for%20reading',
      );
    });

    test('anything else is left to the browser', () {
      expect(app('https://www.audible.com/search?keywords=x'), isNull);
    });
  });

  group('Music for reading', () {
    Widget opener() => Consumer(
      builder: (context, ref, _) {
        ref.watch(spotifyStatusProvider); // loaded before the sheet reads it
        return TextButton(onPressed: () => showMusicSheet(context, ref), child: const Text('open'));
      },
    );

    testWidgets('linked: Open Spotify on top, then your playlists', (tester) async {
      final remote = _FakeRemote()..current = const SpotifyStatus(SpotifyLinkState.linked);
      final links = _FakeOpener();
      await _pump(tester, opener(), remote: remote, opener: links);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final button = tester.getTopLeft(find.byKey(const Key('music-open-spotify')));
      final list = tester.getTopLeft(find.text('Focus'));
      expect(button.dy, lessThan(list.dy));
      expect(find.text('Reading playlists'), findsNothing);

      await tester.tap(find.text('Focus'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('music-open-spotify')));
      await tester.pump();
      expect(links.opened.map((u) => u.toString()), [
        'https://open.spotify.com/playlist/abc123defg',
        'https://open.spotify.com',
      ]);
    });

    testWidgets('linked, with the status still loading: waits for it', (tester) async {
      final remote = _FakeRemote()..current = const SpotifyStatus(SpotifyLinkState.linked);
      await _pump(
        tester,
        Consumer(
          builder: (context, ref, _) =>
              TextButton(onPressed: () => showMusicSheet(context, ref), child: const Text('open')),
        ),
        remote: remote,
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('music-open-spotify')), findsOneWidget);
    });

    testWidgets('a status slower than the wait still switches to playlists', (tester) async {
      final remote = _FakeRemote()
        ..current = const SpotifyStatus(SpotifyLinkState.linked)
        ..statusDelay = const Duration(seconds: 5);
      await _pump(
        tester,
        Consumer(
          builder: (context, ref, _) =>
              TextButton(onPressed: () => showMusicSheet(context, ref), child: const Text('open')),
        ),
        remote: remote,
      );
      await tester.tap(find.text('open'));
      await tester.pump(const Duration(seconds: 3, milliseconds: 100)); // the wait gives up
      await tester.pumpAndSettle();
      expect(find.text('Reading playlists'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2)); // the status arrives
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('music-open-spotify')), findsOneWidget);
    });

    testWidgets('not linked: the search links, as before', (tester) async {
      await _pump(tester, opener(), remote: _FakeRemote());
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Reading playlists'), findsOneWidget);
      expect(find.byKey(const Key('music-open-spotify')), findsNothing);
    });
  });

  group('SpotifyLinkRow', () {
    testWidgets('offers Link Spotify to a signed-in user', (tester) async {
      await _pump(tester, const SpotifyLinkRow(), remote: _FakeRemote());
      expect(find.text('Link Spotify'), findsOneWidget);
    });

    testWidgets('shows nothing when the server is not configured', (tester) async {
      final remote = _FakeRemote()..current = SpotifyStatus.hidden;
      await _pump(tester, const SpotifyLinkRow(), remote: remote);
      expect(find.byKey(const Key('spotify-link')), findsNothing);
    });

    testWidgets('shows nothing when the status check fails', (tester) async {
      final remote = _FakeRemote()..statusError = StateError('offline');
      await _pump(tester, const SpotifyLinkRow(), remote: remote);
      expect(find.byKey(const Key('spotify-link')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('makes no call when nobody is signed in', (tester) async {
      final remote = _FakeRemote();
      await _pump(tester, const SpotifyLinkRow(), remote: remote, uid: null);
      expect(remote.statusCalls, 0);
    });

    testWidgets("opens Spotify's login page", (tester) async {
      final opener = _FakeOpener();
      await _pump(tester, const SpotifyLinkRow(), remote: _FakeRemote(), opener: opener);
      await tester.tap(find.byKey(const Key('spotify-link')));
      await tester.pump();
      await tester.pump();
      expect(opener.opened.single.host, 'accounts.spotify.com');
    });

    testWidgets('explains when the login page cannot open', (tester) async {
      final opener = _FakeOpener()..result = false;
      await _pump(tester, const SpotifyLinkRow(), remote: _FakeRemote(), opener: opener);
      await tester.tap(find.byKey(const Key('spotify-link')));
      await tester.pump();
      await tester.pump();
      expect(find.text('Couldn’t reach Spotify. Try again.'), findsOneWidget);
    });

    testWidgets('explains when starting the login fails', (tester) async {
      final remote = _FakeRemote()..beginLinkError = StateError('down');
      await _pump(tester, const SpotifyLinkRow(), remote: remote);
      await tester.tap(find.byKey(const Key('spotify-link')));
      await tester.pump();
      await tester.pump();
      expect(find.text('Couldn’t reach Spotify. Try again.'), findsOneWidget);
    });

    testWidgets('shows the account after returning from the browser', (tester) async {
      final remote = _FakeRemote();
      await _pump(tester, const SpotifyLinkRow(), remote: remote);
      remote.current = linked;
      _setLifecycle(tester, _hide);
      _setLifecycle(tester, _show);
      await tester.pump();
      await tester.pump();
      expect(find.text('Linked as Ada'), findsOneWidget);
    });

    testWidgets('unlinks after confirming', (tester) async {
      final remote = _FakeRemote()..current = linked;
      await _pump(tester, const SpotifyLinkRow(), remote: remote);
      await tester.tap(find.byKey(const Key('spotify-unlink')));
      await tester.pumpAndSettle();
      expect(remote.disconnectCalls, 0);
      await tester.tap(find.widgetWithText(TextButton, 'Unlink').last);
      await tester.pumpAndSettle();
      expect(remote.disconnectCalls, 1);
      expect(find.text('Link Spotify'), findsOneWidget);
    });

    testWidgets('keeps the link when unlinking is cancelled', (tester) async {
      final remote = _FakeRemote()..current = linked;
      await _pump(tester, const SpotifyLinkRow(), remote: remote);
      await tester.tap(find.byKey(const Key('spotify-unlink')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(remote.disconnectCalls, 0);
    });

    testWidgets('offers Reconnect and Unlink after a login expires', (tester) async {
      final opener = _FakeOpener();
      final remote = _FakeRemote()..current = const SpotifyStatus(SpotifyLinkState.reconnect);
      await _pump(tester, const SpotifyLinkRow(), remote: remote, opener: opener);
      expect(find.text('Reconnect Spotify'), findsOneWidget);
      expect(find.byKey(const Key('spotify-unlink')), findsOneWidget);
      await tester.tap(find.text('Reconnect Spotify'));
      await tester.pump();
      await tester.pump();
      expect(opener.opened, hasLength(1));
    });
  });

  group('SpotifyNowPlayingCard', () {
    testWidgets('does nothing for someone who has not linked', (tester) async {
      final remote = _FakeRemote();
      await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
      await tester.pump(const Duration(minutes: 1));
      expect(remote.nowPlayingCalls, 0);
      expect(find.byKey(const Key('spotify-card')), findsNothing);
    });

    testWidgets('shows the track, artist and Spotify attribution', (tester) async {
      final remote = _FakeRemote()..current = linked;
      await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
      expect(find.text('Gymnopédie No.1'), findsOneWidget);
      expect(find.text('Erik Satie'), findsOneWidget);
      expect(find.text('On Spotify'), findsOneWidget);
      await _finish(tester);
    });

    testWidgets("wears its artwork's colours, and the page's without artwork", (tester) async {
      final red = ColorScheme.fromSeed(seedColor: const Color(0xFFB3261E));
      final remote = _FakeRemote()
        ..current = linked
        ..track = const SpotifyTrack(
          title: 'Song',
          artists: ['A'],
          isPlaying: true,
          imageUrl: 'https://i.test/red',
        );
      final asked = <String>[];
      await _pump(
        tester,
        const SpotifyNowPlayingCard(),
        remote: remote,
        artworkLoader: (url, _) async {
          asked.add(url);
          return red;
        },
      );
      await tester.pump();
      Color accent() => tester.element(find.byKey(const Key('spotify-card'))).chapterColors.accent;
      expect(asked, ['https://i.test/red']);
      expect(accent(), red.primary);

      remote.track = _track; // no artwork
      await tester.pump(SpotifyNowPlayingCard.pollInterval);
      await tester.pump();
      expect(accent(), ChapterColors.light.accent);
      // The colours changing leaves the card's polling alone.
      expect(remote.nowPlayingCalls, 2);
      await _finish(tester);
    });

    testWidgets('links back to the track on Spotify', (tester) async {
      final opener = _FakeOpener();
      final remote = _FakeRemote()..current = linked;
      await _pump(tester, const SpotifyNowPlayingCard(), remote: remote, opener: opener);
      await tester.tap(find.byKey(const Key('spotify-track')));
      await tester.pump();
      expect(opener.opened.single.toString(), _track.url);
      await _finish(tester);
    });

    testWidgets('polls every 15 seconds', (tester) async {
      final remote = _FakeRemote()..current = linked;
      await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
      expect(remote.nowPlayingCalls, 1);
      await tester.pump(const Duration(seconds: 14));
      expect(remote.nowPlayingCalls, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(remote.nowPlayingCalls, 2);
      await _finish(tester);
    });

    testWidgets('stops polling while the app is hidden and resumes after', (tester) async {
      final remote = _FakeRemote()..current = linked;
      await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
      _setLifecycle(tester, _hide);
      await tester.pump(const Duration(minutes: 5));
      expect(remote.nowPlayingCalls, 1);
      _setLifecycle(tester, _show);
      await tester.pump();
      expect(remote.nowPlayingCalls, 2);
      await _finish(tester);
    });

    testWidgets('stops polling when removed from the screen', (tester) async {
      final remote = _FakeRemote()..current = linked;
      await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
      await _finish(tester);
      await tester.pump(const Duration(minutes: 5));
      expect(remote.nowPlayingCalls, 1);
    });

    testWidgets('hides itself on failure and retries a minute later', (tester) async {
      final remote = _FakeRemote()
        ..current = linked
        ..nowPlayingFailure = SpotifyFailure.other;
      await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
      expect(find.byKey(const Key('spotify-card')), findsNothing);
      await tester.pump(const Duration(seconds: 59));
      expect(remote.nowPlayingCalls, 1);
      remote.nowPlayingFailure = null;
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(remote.nowPlayingCalls, 2);
      expect(find.byKey(const Key('spotify-card')), findsOneWidget);
      await _finish(tester);
    });

    testWidgets('stops when the login has expired', (tester) async {
      final remote = _FakeRemote()
        ..current = linked
        ..nowPlayingFailure = SpotifyFailure.reconnect;
      await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
      remote.current = const SpotifyStatus(SpotifyLinkState.reconnect);
      await tester.pump();
      await tester.pump();
      expect(remote.statusCalls, 2);
      await tester.pump(const Duration(minutes: 5));
      expect(remote.nowPlayingCalls, 1);
      expect(find.byKey(const Key('spotify-card')), findsNothing);
    });

    testWidgets('pauses and refreshes soon after', (tester) async {
      final remote = _FakeRemote()..current = linked;
      await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
      await tester.tap(find.byKey(const Key('spotify-toggle')));
      await tester.pump();
      expect(remote.pauseCalls, 1);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      await tester.pump(SpotifyNowPlayingCard.afterCommand);
      expect(remote.nowPlayingCalls, 2);
      await _finish(tester);
    });

    testWidgets('resumes a paused track without choosing a playlist', (tester) async {
      final remote = _FakeRemote()
        ..current = linked
        ..track = _track.withPlaying(false);
      await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
      await tester.tap(find.byKey(const Key('spotify-toggle')));
      await tester.pump();
      expect(remote.played, [null]);
      await _finish(tester);
    });

    for (final (failure, message) in const [
      (
        SpotifyFailure.noDevice,
        'Spotify can’t find a device to play on. Open Spotify, then try again.',
      ),
      (SpotifyFailure.premiumRequired, 'Controlling playback needs Spotify Premium.'),
      (SpotifyFailure.other, 'Spotify couldn’t do that. Try again.'),
    ]) {
      testWidgets('explains $failure', (tester) async {
        final remote = _FakeRemote()
          ..current = linked
          ..commandFailure = failure;
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        await tester.tap(find.byKey(const Key('spotify-toggle')));
        await tester.pump();
        expect(find.text(message), findsOneWidget);
        expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
        await _finish(tester);
      });
    }

    testWidgets('offers playlists when nothing is playing, and starts one', (tester) async {
      final remote = _FakeRemote()
        ..current = linked
        ..track = null;
      await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
      expect(find.text('Spotify says nothing is playing'), findsOneWidget);
      await tester.tap(find.byKey(const Key('spotify-choose-playlist')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Focus'));
      await tester.pumpAndSettle();
      expect(remote.played, ['abc123defg']);
      // Once Spotify has caught up, the card shows what the playlist started.
      remote.track = _track;
      await tester.pump(SpotifyNowPlayingCard.afterCommand);
      await tester.pump();
      expect(find.text('Gymnopédie No.1'), findsOneWidget);
      await _finish(tester);
    });

    testWidgets('music Spotify missed shows on return from opening it', (tester) async {
      final opener = _FakeOpener();
      final remote = _FakeRemote()
        ..current = linked
        ..track = null;
      await _pump(tester, const SpotifyNowPlayingCard(), remote: remote, opener: opener);
      expect(find.text('Already listening? Open Spotify, then come back.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('spotify-open')));
      await tester.pump();
      expect(opener.opened.single, ExternalLinks.spotifyHome);

      _setLifecycle(tester, _hide);
      remote.track = _track;
      _setLifecycle(tester, _show);
      await tester.pump();
      await tester.pump();
      expect(find.text('Gymnopédie No.1'), findsOneWidget);
      await _finish(tester);
    });

    testWidgets('a playlist with no device to play on opens in Spotify', (tester) async {
      final opener = _FakeOpener();
      final remote = _FakeRemote()
        ..current = linked
        ..track = null
        ..commandFailure = SpotifyFailure.noDevice;
      await _pump(tester, const SpotifyNowPlayingCard(), remote: remote, opener: opener);
      await tester.tap(find.byKey(const Key('spotify-choose-playlist')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Focus'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Spotify can’t find a device to play on. Open this playlist in Spotify to start it there.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(SnackBarAction, 'Open Spotify'));
      await tester.pump();
      expect(opener.opened.single, ExternalLinks.spotifyPlaylist('abc123defg'));
      await _finish(tester);
    });

    testWidgets('the no-device message goes away by itself', (tester) async {
      final remote = _FakeRemote()
        ..current = linked
        ..commandFailure = SpotifyFailure.noDevice;
      await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
      await tester.tap(find.byKey(const Key('spotify-toggle')));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      await _finish(tester);
    });

    testWidgets('an ad is not called nothing playing', (tester) async {
      final remote = _FakeRemote()
        ..current = linked
        ..track = null
        ..otherPlaying = true;
      await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
      expect(find.textContaining('such as an ad'), findsOneWidget);
      expect(find.text('Spotify says nothing is playing'), findsNothing);
      await _finish(tester);
    });

    group('progress', () {
      const quarter = SpotifyTrack(
        title: 'Song',
        artists: ['A'],
        isPlaying: true,
        position: Duration(seconds: 50),
        length: Duration(seconds: 200),
      );
      double fill(WidgetTester tester) => tester
          .widget<FractionallySizedBox>(find.byKey(const Key('spotify-progress')))
          .widthFactor!;

      testWidgets('fills the whole card, from the start, to where the track is', (tester) async {
        final remote = _FakeRemote()
          ..current = linked
          ..track = quarter;
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        expect(fill(tester), closeTo(0.25, 0.001));
        final card = tester.getRect(find.byKey(const Key('spotify-card')));
        final full = tester.getRect(
          find.ancestor(
            of: find.byKey(const Key('spotify-progress')),
            matching: find.byType(Positioned),
          ),
        );
        expect(full.height, closeTo(card.height, 2));
        expect(full.width, closeTo(card.width, 2));
        await _finish(tester);
      });

      testWidgets('moves on while playing, and stops when paused', (tester) async {
        final remote = _FakeRemote()
          ..current = linked
          ..track = quarter;
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        await tester.pump(); // The fill starts on its first frame.
        await tester.pump(const Duration(seconds: 10));
        expect(fill(tester), closeTo(0.30, 0.001));
        await tester.tap(find.byKey(const Key('spotify-toggle')));
        await tester.pump();
        // Spotify, asked again after the pause, says where it stopped.
        remote.track = const SpotifyTrack(
          title: 'Song',
          artists: ['A'],
          isPlaying: false,
          position: Duration(seconds: 60),
          length: Duration(seconds: 200),
        );
        await tester.pump(const Duration(seconds: 4));
        expect(remote.nowPlayingCalls, 2);
        expect(fill(tester), closeTo(0.30, 0.001));
        await tester.pump(const Duration(seconds: 4));
        expect(fill(tester), closeTo(0.30, 0.001));
        await _finish(tester);
      });

      testWidgets('stays put for a paused track', (tester) async {
        final remote = _FakeRemote()
          ..current = linked
          ..track = quarter.withPlaying(false);
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        await tester.pump(const Duration(seconds: 10));
        expect(fill(tester), closeTo(0.25, 0.001));
        await _finish(tester);
      });

      testWidgets('has no fill without a position or length', (tester) async {
        final remote = _FakeRemote()..current = linked; // _track has neither
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        expect(find.text('Gymnopédie No.1'), findsOneWidget);
        expect(find.byKey(const Key('spotify-progress')), findsNothing);
        await _finish(tester);
      });

      testWidgets('looks for the next track soon after this one ends', (tester) async {
        final remote = _FakeRemote()
          ..current = linked
          ..track = const SpotifyTrack(
            title: 'Song',
            artists: ['A'],
            isPlaying: true,
            position: Duration(seconds: 195),
            length: Duration(seconds: 200),
          );
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        expect(remote.nowPlayingCalls, 1);
        await tester.pump(const Duration(seconds: 6));
        expect(remote.nowPlayingCalls, 2);
        await _finish(tester);
      });
    });

    group('play and pause', () {
      testWidgets('changes the button before Spotify answers', (tester) async {
        final remote = _FakeRemote()
          ..current = linked
          ..commandDelay = const Duration(seconds: 2);
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        await tester.tap(find.byKey(const Key('spotify-toggle')));
        await tester.pump();
        expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
        expect(remote.pauseCalls, 0);
        await tester.pump(const Duration(seconds: 2));
        expect(remote.pauseCalls, 1);
        expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
        await _finish(tester);
      });

      testWidgets('Spotify ends up doing the last tap', (tester) async {
        final remote = _FakeRemote()
          ..current = linked
          ..commandDelay = const Duration(seconds: 2);
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        for (var i = 0; i < 3; i++) {
          await tester.tap(find.byKey(const Key('spotify-toggle')));
          await tester.pump();
        }
        expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 2));
        // Pause is sent at once. The Play and Pause tapped while it was on its
        // way cancel out, so nothing more is sent.
        expect(remote.commands, ['pause']);
        expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
        await _finish(tester);
      });

      testWidgets('a tap during the send is sent after it', (tester) async {
        final remote = _FakeRemote()
          ..current = linked
          ..commandDelay = const Duration(seconds: 2);
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        await tester.tap(find.byKey(const Key('spotify-toggle')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('spotify-toggle')));
        await tester.pump();
        expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 2));
        expect(remote.commands, ['pause', 'play']);
        expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
        await _finish(tester);
      });

      testWidgets("a poll that hasn't caught up doesn't undo the tap", (tester) async {
        // Spotify keeps saying it's playing after the pause.
        final remote = _FakeRemote()..current = linked;
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        await tester.tap(find.byKey(const Key('spotify-toggle')));
        await tester.pump();
        await tester.pump(SpotifyNowPlayingCard.afterCommand);
        await tester.pump();
        expect(remote.nowPlayingCalls, 2);
        expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
        // Once the hold is over, what Spotify says is shown again.
        await tester.pump(SpotifyNowPlayingCard.pollInterval);
        await tester.pump();
        expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
        await _finish(tester);
      });

      testWidgets('a failure puts the button back after a slow answer', (tester) async {
        final remote = _FakeRemote()
          ..current = linked
          ..commandDelay = const Duration(seconds: 2)
          ..commandFailure = SpotifyFailure.other;
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        await tester.tap(find.byKey(const Key('spotify-toggle')));
        await tester.pump();
        expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
        expect(find.text('Spotify couldn’t do that. Try again.'), findsOneWidget);
        await _finish(tester);
      });
    });

    group('layout and controls', () {
      const episode = SpotifyTrack(
        title: 'Episode 1',
        artists: ['A Show'],
        isPlaying: true,
        kind: SpotifyItemKind.episode,
        imageUrl: 'https://i.test/episode',
        position: Duration(seconds: 100),
        length: Duration(seconds: 1000),
      );
      double fill(WidgetTester tester) => tester
          .widget<FractionallySizedBox>(find.byKey(const Key('spotify-progress')))
          .widthFactor!;

      testWidgets('the artwork, blurred, sits behind the card', (tester) async {
        final remote = _FakeRemote()
          ..current = linked
          ..track = episode;
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        expect(find.byKey(const Key('spotify-backdrop')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('spotify-backdrop')),
            matching: find.byType(ImageFiltered),
          ),
          findsOneWidget,
        );
        await _finish(tester);
      });

      testWidgets('no artwork, no backdrop', (tester) async {
        final remote = _FakeRemote()..current = linked; // _track has no artwork
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        expect(find.byKey(const Key('spotify-backdrop')), findsNothing);
        expect(find.byKey(const Key('spotify-card')), findsOneWidget);
        await _finish(tester);
      });

      testWidgets('Play/Pause is a rounded square', (tester) async {
        final remote = _FakeRemote()..current = linked;
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        final button = tester.widget<IconButton>(find.byKey(const Key('spotify-toggle')));
        final shape = button.style!.shape!.resolve({})! as RoundedRectangleBorder;
        expect(shape.borderRadius, BorderRadius.circular(ChapterRadius.md));
        final size = tester.getSize(find.byKey(const Key('spotify-toggle')));
        expect(size.width, size.height);
        await _finish(tester);
      });

      testWidgets('Choose a playlist sits below the card, outside it', (tester) async {
        final remote = _FakeRemote()..current = linked;
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        final card = tester.getRect(find.byKey(const Key('spotify-card')));
        final choose = tester.getRect(find.byKey(const Key('spotify-choose-playlist')));
        expect(choose.top, greaterThanOrEqualTo(card.bottom));
        expect(
          find.descendant(
            of: find.byKey(const Key('spotify-card')),
            matching: find.byKey(const Key('spotify-choose-playlist')),
          ),
          findsNothing,
        );
        expect(find.text('Choose a playlist'), findsOneWidget);
        await _finish(tester);
      });

      testWidgets('the controls share the row with the artwork and titles', (tester) async {
        final remote = _FakeRemote()
          ..current = linked
          ..track = episode;
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        final track = tester.getRect(find.byKey(const Key('spotify-track')));
        final card = tester.getRect(find.byKey(const Key('spotify-card')));
        for (final key in ['spotify-back', 'spotify-toggle', 'spotify-forward']) {
          final button = tester.getRect(find.byKey(Key(key)));
          expect(button.left, greaterThanOrEqualTo(track.right), reason: key);
          expect(button.center.dy, closeTo(track.center.dy, 1), reason: key);
        }
        // No taller than its one row and the padding.
        expect(card.height, lessThanOrEqualTo(track.height + 2 * ChapterSpacing.sm + 2));
        await _finish(tester);
      });

      testWidgets('a song has Previous and Next', (tester) async {
        final remote = _FakeRemote()..current = linked;
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        expect(find.byKey(const Key('spotify-back')), findsNothing);
        await tester.tap(find.byKey(const Key('spotify-next')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('spotify-previous')));
        await tester.pump();
        expect(remote.commands, ['next', 'previous']);
        // The new track shows once Spotify has caught up.
        await tester.pump(SpotifyNowPlayingCard.afterCommand);
        expect(remote.nowPlayingCalls, 2);
        await _finish(tester);
      });

      testWidgets('Next starts the fill again at once', (tester) async {
        final remote = _FakeRemote()
          ..current = linked
          ..track = episode.withPlaying(false);
        // A song with a length, so there is a fill.
        remote.track = const SpotifyTrack(
          title: 'Song',
          artists: ['A'],
          isPlaying: false,
          position: Duration(seconds: 100),
          length: Duration(seconds: 200),
        );
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        expect(fill(tester), closeTo(0.5, 0.001));
        await tester.tap(find.byKey(const Key('spotify-next')));
        await tester.pump();
        expect(fill(tester), 0);
        await _finish(tester);
      });

      for (final kind in [SpotifyItemKind.episode, SpotifyItemKind.chapter]) {
        testWidgets('a $kind jumps 15 seconds, and the fill moves at once', (tester) async {
          final remote = _FakeRemote()
            ..current = linked
            ..track = SpotifyTrack(
              title: 'Part',
              artists: const ['A'],
              isPlaying: false,
              kind: kind,
              position: const Duration(seconds: 100),
              length: const Duration(seconds: 1000),
            );
          await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
          expect(find.byKey(const Key('spotify-next')), findsNothing);
          await tester.tap(find.byKey(const Key('spotify-forward')));
          await tester.pump();
          expect(fill(tester), closeTo(0.115, 0.001));
          expect(remote.seeks.last, const Duration(seconds: 115));
          await tester.tap(find.byKey(const Key('spotify-back')));
          await tester.pump();
          await tester.tap(find.byKey(const Key('spotify-back')));
          await tester.pump();
          expect(remote.seeks, const [
            Duration(seconds: 115),
            Duration(seconds: 100),
            Duration(seconds: 85),
          ]);
          // Spotify, asked again too soon, still says 100 s: the fill stays put.
          await tester.pump(SpotifyNowPlayingCard.afterCommand);
          await tester.pump();
          expect(remote.nowPlayingCalls, 2);
          expect(fill(tester), closeTo(0.085, 0.001));
          await _finish(tester);
        });
      }

      testWidgets('Back stops at the start, Forward at the end', (tester) async {
        final remote = _FakeRemote()
          ..current = linked
          ..track = const SpotifyTrack(
            title: 'Part',
            artists: ['A'],
            isPlaying: false,
            kind: SpotifyItemKind.episode,
            position: Duration(seconds: 5),
            length: Duration(seconds: 20),
          );
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        await tester.tap(find.byKey(const Key('spotify-back')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('spotify-forward')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('spotify-forward')));
        await tester.pump();
        expect(remote.seeks, const [Duration.zero, Duration(seconds: 15), Duration(seconds: 20)]);
        await _finish(tester);
      });

      testWidgets('a failed jump goes back to where Spotify is', (tester) async {
        final remote = _FakeRemote()
          ..current = linked
          ..track = episode.withPlaying(false);
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        remote.commandFailure = SpotifyFailure.other;
        await tester.tap(find.byKey(const Key('spotify-forward')));
        await tester.pump();
        await tester.pump();
        expect(find.text('Spotify couldn’t do that. Try again.'), findsOneWidget);
        expect(fill(tester), closeTo(0.1, 0.001));
        await _finish(tester);
      });

      testWidgets('an episode without a length skips instead', (tester) async {
        final remote = _FakeRemote()
          ..current = linked
          ..track = const SpotifyTrack(
            title: 'Part',
            artists: ['A'],
            isPlaying: true,
            kind: SpotifyItemKind.episode,
          );
        await _pump(tester, const SpotifyNowPlayingCard(), remote: remote);
        expect(find.byKey(const Key('spotify-next')), findsOneWidget);
        expect(find.byKey(const Key('spotify-forward')), findsNothing);
        await _finish(tester);
      });

      for (final track in [_track, episode]) {
        testWidgets('${track.kind} fits a narrow phone at 2x text', (tester) async {
          tester.view
            ..physicalSize = const Size(320, 640)
            ..devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final remote = _FakeRemote()
            ..current = linked
            ..track = track.withPlaying(false);
          await _pump(
            tester,
            const SingleChildScrollView(child: SpotifyNowPlayingCard()),
            remote: remote,
          );
          expect(tester.takeException(), isNull);
          await _finish(tester);
        });
      }
    });

    testWidgets('the empty card fits a narrow phone at 2x text', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final remote = _FakeRemote()
        ..current = linked
        ..track = null;
      // Scrolls, as on the session screen.
      await _pump(
        tester,
        const SingleChildScrollView(child: SpotifyNowPlayingCard()),
        remote: remote,
      );
      expect(tester.takeException(), isNull);
      await _finish(tester);
    });
  });

  group('status provider', () {
    test('turns any failure into hidden', () async {
      final remote = _FakeRemote()..statusError = StateError('offline');
      final container = ProviderContainer(
        overrides: [
          spotifyRemoteProvider.overrideWithValue(remote),
          currentUserIdProvider.overrideWithValue('u1'),
        ],
      );
      addTearDown(container.dispose);
      final status = await container.read(spotifyStatusProvider.future);
      expect(status.state, SpotifyLinkState.hidden);
    });
  });

  group('CallableSpotifyRemote', () {
    late _FakeCatalogRemote fake;
    late CallableSpotifyRemote remote;

    setUp(() {
      fake = _FakeCatalogRemote();
      remote = CallableSpotifyRemote(fake);
    });

    test('hides the row when the server is not configured', () async {
      fake.response = {'available': false, 'state': 'unlinked', 'displayName': null};
      expect((await remote.status()).state, SpotifyLinkState.hidden);
    });

    test('reads a linked status', () async {
      fake.response = {'available': true, 'state': 'linked', 'displayName': 'Ada'};
      final status = await remote.status();
      expect(status.state, SpotifyLinkState.linked);
      expect(status.displayName, 'Ada');
    });

    test('reads a track and no track', () async {
      fake.response = {
        'track': {
          'title': 'Song',
          'artists': <Object?>['A'],
          'isPlaying': true,
          'imageUrl': null,
          'url': null,
        },
      };
      final song = (await remote.nowPlaying()).track!;
      expect(song.title, 'Song');
      // A server older than the app sends no position or length.
      expect(song.progress, isNull);
      fake.response = {
        'track': {
          'title': 'Song',
          'artists': <Object?>['A'],
          'isPlaying': true,
          'progressMs': 30000,
          'durationMs': 120000,
        },
      };
      final timed = (await remote.nowPlaying()).track!;
      expect(timed.position, const Duration(seconds: 30));
      expect(timed.length, const Duration(minutes: 2));
      expect(timed.progress, 0.25);
      expect(timed.withPlaying(false).progress, 0.25);
      // A server older than the app says nothing of the kind: a song.
      expect(timed.kind, SpotifyItemKind.track);
      fake.response = {
        'track': {
          'title': 'Chapter 1',
          'artists': <Object?>['Dracula'],
          'isPlaying': true,
          'kind': 'chapter',
        },
      };
      final chapter = (await remote.nowPlaying()).track!;
      expect(chapter.kind, SpotifyItemKind.chapter);
      expect(chapter.withPlaying(false).kind, SpotifyItemKind.chapter);
      // A server older than the app sends only the track.
      fake.response = {'track': null};
      final nothing = await remote.nowPlaying();
      expect(nothing.track, isNull);
      expect(nothing.isPlaying, isFalse);
      fake.response = {'track': null, 'isPlaying': true};
      expect((await remote.nowPlaying()).isPlaying, isTrue);
    });

    test('skips and seeks', () async {
      fake.response = {'ok': true};
      await remote.next();
      expect(fake.name, 'spotifySkip');
      expect(fake.data, {'direction': 'next'});
      await remote.previous();
      expect(fake.name, 'spotifySkip');
      expect(fake.data, {'direction': 'previous'});
      await remote.seek(const Duration(seconds: 75));
      expect(fake.name, 'spotifySeek');
      expect(fake.data, {'positionMs': 75000});
    });

    test('omits the playlist when resuming', () async {
      fake.response = {'ok': true};
      await remote.play();
      expect(fake.data, isEmpty);
      await remote.play(playlistId: 'abc');
      expect(fake.data, {'playlistId': 'abc'});
    });

    for (final (message, failure) in const [
      ('not-linked', SpotifyFailure.notLinked),
      ('reconnect', SpotifyFailure.reconnect),
      ('no-device', SpotifyFailure.noDevice),
      ('premium-required', SpotifyFailure.premiumRequired),
      ('rate-limited', SpotifyFailure.other),
    ]) {
      test('maps $message', () async {
        fake.error = CatalogRemoteException('failed-precondition', message);
        await expectLater(
          remote.pause(),
          throwsA(isA<SpotifyException>().having((e) => e.failure, 'failure', failure)),
        );
      });
    }

    test('wraps unexpected errors', () async {
      fake.error = StateError('no firebase');
      await expectLater(
        remote.nowPlaying(),
        throwsA(isA<SpotifyException>().having((e) => e.failure, 'f', SpotifyFailure.other)),
      );
    });
  });
}
