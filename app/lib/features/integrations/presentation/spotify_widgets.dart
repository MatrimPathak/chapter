import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/presentation/cover_palette.dart';
import '../domain/integration.dart';
import '../domain/spotify.dart';
import 'integrations_providers.dart';

/// Link, Reconnect or Unlink, in Profile. The only place to change the link.
class SpotifyLinkRow extends ConsumerStatefulWidget {
  const SpotifyLinkRow({super.key});

  @override
  ConsumerState<SpotifyLinkRow> createState() => _SpotifyLinkRowState();
}

class _SpotifyLinkRowState extends ConsumerState<SpotifyLinkRow> {
  // Spotify's login happens in the browser, so look again on the way back.
  late final _lifecycle = AppLifecycleListener(
    onResume: () => ref.invalidate(spotifyStatusProvider),
  );
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _lifecycle; // Starts listening.
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _link() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    var opened = false;
    try {
      final url = await ref.read(spotifyRemoteProvider).beginLink();
      opened = await ref.read(linkOpenerProvider).open(url);
    } on Object {
      opened = false;
    }
    if (!opened) messenger.showSnackBar(SnackBar(content: Text(l10n.spotifyLinkFailed)));
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _unlink() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showChapterConfirmDialog(
      context: context,
      title: l10n.spotifyUnlinkTitle,
      body: l10n.spotifyUnlinkBody,
      confirmLabel: l10n.spotifyUnlink,
      cancelLabel: l10n.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(spotifyRemoteProvider).disconnect();
      ref.invalidate(spotifyStatusProvider);
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(l10n.spotifyLinkFailed)));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(spotifyStatusProvider).value ?? SpotifyStatus.hidden;
    final unlink = TextButton(
      key: const Key('spotify-unlink'),
      onPressed: _busy ? null : _unlink,
      child: Text(l10n.spotifyUnlink),
    );
    final name = status.displayName;
    return switch (status.state) {
      SpotifyLinkState.hidden => const SizedBox.shrink(),
      SpotifyLinkState.unlinked => ListTile(
        key: const Key('spotify-link'),
        leading: const Icon(Icons.music_note_outlined),
        title: Text(l10n.spotifyLink),
        subtitle: Text(l10n.spotifyLinkBody),
        trailing: const Icon(Icons.open_in_new, size: 18),
        enabled: !_busy,
        onTap: _link,
      ),
      SpotifyLinkState.linked => ListTile(
        key: const Key('spotify-linked'),
        leading: const Icon(Icons.music_note_outlined),
        title: Text(l10n.integrationSpotify),
        subtitle: Text(name == null ? l10n.spotifyLinked : l10n.spotifyLinkedAs(name)),
        trailing: unlink,
      ),
      SpotifyLinkState.reconnect => ListTile(
        key: const Key('spotify-reconnect'),
        leading: const Icon(Icons.music_note_outlined),
        title: Text(l10n.spotifyReconnect),
        subtitle: Text(l10n.spotifyReconnectBody),
        trailing: unlink,
        enabled: !_busy,
        onTap: _link,
      ),
    };
  }
}

/// What's playing, on the reading timer, for linked users only. Polls only
/// while this is on screen and the app is visible. If Spotify fails, this
/// simply isn't there; the timer never depends on it.
///
/// The card fills from left to right as the track plays. Between polls the
/// fill moves on by itself, from the position Spotify last gave.
class SpotifyNowPlayingCard extends ConsumerStatefulWidget {
  const SpotifyNowPlayingCard({super.key});

  static const pollInterval = Duration(seconds: 15);
  static const retryInterval = Duration(seconds: 60);
  static const afterCommand = Duration(milliseconds: 1500);

  /// How long after Play or Pause the card keeps showing what was tapped:
  /// Spotify can go on reporting the old state for a few seconds.
  static const holdAfterCommand = Duration(seconds: 5);

  /// How long after a track should have ended to look for the next one.
  static const afterTrackEnds = Duration(seconds: 1);

  /// How far Back and Forward go in a podcast episode or audiobook chapter.
  static const jumpBy = Duration(seconds: 15);

  @override
  ConsumerState<SpotifyNowPlayingCard> createState() => _SpotifyNowPlayingCardState();
}

class _SpotifyNowPlayingCardState extends ConsumerState<SpotifyNowPlayingCard>
    with SingleTickerProviderStateMixin {
  late final AppLifecycleListener _lifecycle;
  late final AnimationController _progress = AnimationController(vsync: this);
  Timer? _timer;
  SpotifyTrack? _track;

  /// Play (true) or Pause (false) as last tapped, while Spotify is being told
  /// or [_hold] runs. Polls show this instead of what Spotify says.
  bool? _wantPlaying;
  bool _sending = false;
  Timer? _hold;

  /// While it runs, after Back or Forward, polls leave the fill where it was
  /// put: Spotify can report the old position for a moment.
  Timer? _seekHold;
  bool _otherPlaying = false;
  bool _linked = false;
  bool _visible = true;
  bool _fetching = false;
  bool _loaded = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _visible = false;
        _timer?.cancel();
      },
      onShow: () {
        _visible = true;
        unawaited(_poll());
      },
    );
    ref.listenManual(spotifyStatusProvider, (_, next) {
      final linked = next.value?.state == SpotifyLinkState.linked;
      if (linked == _linked) return;
      _linked = linked;
      if (linked) {
        unawaited(_poll());
      } else {
        _timer?.cancel();
      }
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _hold?.cancel();
    _seekHold?.cancel();
    _progress.dispose();
    _lifecycle.dispose();
    super.dispose();
  }

  /// Puts the fill where [track] is, and runs it on from there while it plays.
  void _followProgress(SpotifyTrack? track) {
    final progress = track?.progress;
    final length = track?.length;
    if (track == null || progress == null || length == null) {
      _progress.value = 0;
      return;
    }
    _progress.value = progress;
    if (track.isPlaying) _playOn(length);
  }

  /// Runs the fill on from where it is to the end of a track [length] long.
  void _playOn(Duration length) {
    final left = length * (1 - _progress.value);
    if (left > Duration.zero) unawaited(_progress.animateTo(1, duration: left));
  }

  /// When to look again: sooner when the track ends before the next poll.
  static Duration _nextPoll(SpotifyTrack? track) {
    final progress = track?.progress;
    final length = track?.length;
    if (track == null || !track.isPlaying || progress == null || length == null) {
      return SpotifyNowPlayingCard.pollInterval;
    }
    final ends = length * (1 - progress) + SpotifyNowPlayingCard.afterTrackEnds;
    return ends < SpotifyNowPlayingCard.pollInterval ? ends : SpotifyNowPlayingCard.pollInterval;
  }

  void _schedule(Duration delay) {
    _timer?.cancel();
    if (mounted && _linked && _visible) _timer = Timer(delay, () => unawaited(_poll()));
  }

  Future<void> _poll() async {
    _timer?.cancel();
    if (!_linked || !_visible || _fetching) return;
    _fetching = true;
    var next = SpotifyNowPlayingCard.pollInterval;
    try {
      final now = await ref.read(spotifyRemoteProvider).nowPlaying();
      if (mounted) {
        // Just after a tap Spotify may not have caught up: keep the tap.
        final want = _wantPlaying;
        final track = want == null ? now.track : now.track?.withPlaying(want);
        setState(() {
          _track = track;
          _otherPlaying = now.track == null && now.isPlaying;
          _loaded = true;
          _failed = false;
        });
        if (_seekHold == null) {
          _followProgress(track);
          next = _nextPoll(track);
        }
      }
    } on SpotifyException catch (e) {
      if (!mounted) return;
      setState(() => _failed = true);
      if (_endsLink(e.failure)) {
        ref.invalidate(spotifyStatusProvider);
        return;
      }
      next = SpotifyNowPlayingCard.retryInterval;
    } on Object {
      // A malformed reply must never stop polling or reach the timer.
      if (!mounted) return;
      setState(() => _failed = true);
      next = SpotifyNowPlayingCard.retryInterval;
    } finally {
      _fetching = false;
    }
    _schedule(next);
  }

  static bool _endsLink(SpotifyFailure failure) =>
      failure == SpotifyFailure.reconnect || failure == SpotifyFailure.notLinked;

  /// Runs a playback command, explaining any failure. With no device to play
  /// on, offers [fallback] in Spotify: opening its app is what makes the phone
  /// available again.
  Future<bool> _command(Future<void> Function() run, {Uri? fallback}) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await run();
    } on SpotifyException catch (e) {
      if (_endsLink(e.failure)) ref.invalidate(spotifyStatusProvider);
      final noDevice = e.failure == SpotifyFailure.noDevice;
      messenger.showSnackBar(
        SnackBar(
          content: Text(switch (e.failure) {
            SpotifyFailure.noDevice =>
              fallback == null ? l10n.spotifyNoDevice : l10n.spotifyNoDevicePlaylist,
            SpotifyFailure.premiumRequired => l10n.spotifyPremiumRequired,
            _ => l10n.spotifyCommandFailed,
          }),
          // Long enough to read and tap, but never left over the timer.
          duration: Duration(seconds: noDevice ? 10 : 4),
          persist: false,
          action: noDevice
              ? SnackBarAction(
                  label: l10n.musicOpenSpotify,
                  onPressed: () {
                    if (mounted) _open(fallback ?? ExternalLinks.spotifyHome);
                  },
                )
              : null,
        ),
      );
      return false;
    }
    return true;
  }

  void _open(Uri uri) => unawaited(openExternal(context, ref, uri));

  /// Shows [playing] at once, fill included: Spotify takes a moment to answer
  /// and the card shouldn't wait for it.
  void _show(bool playing) {
    final track = _track;
    if (track == null) return;
    setState(() => _track = track.withPlaying(playing));
    final length = track.length;
    if (!playing) {
      _progress.stop();
    } else if (track.progress != null && length != null) {
      _playOn(length);
    }
  }

  /// Play or Pause changes the button straight away. Taps made while Spotify
  /// is still being told are kept, and Spotify ends up doing the last one.
  void _toggle() {
    final track = _track;
    if (track == null) return;
    _hold?.cancel();
    _hold = null;
    final want = !track.isPlaying;
    _wantPlaying = want;
    _show(want);
    if (!_sending) unawaited(_send(was: track.isPlaying));
  }

  /// Tells Spotify until it is doing what was last tapped. [was] is what it
  /// was doing before the first tap.
  Future<void> _send({required bool was}) async {
    _sending = true;
    bool? told;
    var ok = true;
    while (mounted && _wantPlaying != null && _wantPlaying != told) {
      final want = _wantPlaying!;
      final remote = ref.read(spotifyRemoteProvider);
      ok = await _command(want ? remote.play : remote.pause);
      if (!ok) break;
      told = want;
    }
    _sending = false;
    if (!mounted) return;
    if (!ok) {
      // Back to what Spotify is really doing.
      _wantPlaying = null;
      _show(told ?? was);
      return;
    }
    _hold = Timer(SpotifyNowPlayingCard.holdAfterCommand, () {
      _hold = null;
      _wantPlaying = null;
    });
    _schedule(SpotifyNowPlayingCard.afterCommand);
  }

  /// Previous or Next. The fill starts again at once; the new track shows
  /// once Spotify has caught up.
  Future<void> _skip({required bool next}) async {
    _seekHold?.cancel();
    _seekHold = null;
    _progress.value = 0;
    final track = _track;
    final length = track?.length;
    if (track != null && track.isPlaying && length != null) _playOn(length);
    final remote = ref.read(spotifyRemoteProvider);
    if (await _command(next ? remote.next : remote.previous)) {
      _schedule(SpotifyNowPlayingCard.afterCommand);
    }
  }

  /// Back or forward [by], never outside the track. The fill moves at once,
  /// and keeps where it was put until Spotify has caught up.
  Future<void> _jump(Duration by) async {
    final track = _track;
    final length = track?.length;
    if (track == null || length == null || length <= Duration.zero) return;
    final now = length * _progress.value;
    var to = now + by;
    if (to < Duration.zero) to = Duration.zero;
    if (to > length) to = length;
    _progress.value = to.inMilliseconds / length.inMilliseconds;
    if (track.isPlaying) _playOn(length);
    _seekHold?.cancel();
    _seekHold = Timer(SpotifyNowPlayingCard.holdAfterCommand, () => _seekHold = null);
    final ok = await _command(() => ref.read(spotifyRemoteProvider).seek(to));
    if (!mounted) return;
    if (ok) {
      _schedule(SpotifyNowPlayingCard.afterCommand);
    } else {
      // Back to where Spotify really is.
      _seekHold?.cancel();
      _seekHold = null;
      unawaited(_poll());
    }
  }

  Future<void> _choosePlaylist() async {
    final playlist = await showChapterSheet<SpotifyPlaylist>(
      context: context,
      title: AppLocalizations.of(context).spotifyPlaylistsTitle,
      builder: (_) => const SpotifyPlaylistList(),
    );
    if (playlist == null || !mounted) return;
    final remote = ref.read(spotifyRemoteProvider);
    final done = await _command(
      () => remote.play(playlistId: playlist.id),
      fallback: ExternalLinks.spotifyPlaylist(playlist.id),
    );
    // Shows what the playlist started once Spotify has caught up.
    if (done) _schedule(SpotifyNowPlayingCard.afterCommand);
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(spotifyStatusProvider).value;
    if (status?.state != SpotifyLinkState.linked || !_loaded || _failed) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final track = _track;
    final choose = TextButton.icon(
      key: const Key('spotify-choose-playlist'),
      icon: const Icon(Icons.queue_music_rounded, size: 18),
      label: Text(l10n.spotifyChoosePlaylist),
      style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
      onPressed: () => unawaited(_choosePlaylist()),
    );
    final content = track == null
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.music_note_outlined),
                  const SizedBox(width: ChapterSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_otherPlaying ? l10n.spotifyOtherPlaying : l10n.spotifyNothingPlaying),
                        if (!_otherPlaying)
                          Text(l10n.spotifyNothingPlayingHint, style: context.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                key: const Key('spotify-open'),
                icon: const Icon(Icons.open_in_new, size: 18),
                label: Text(l10n.musicOpenSpotify),
                onPressed: () => _open(ExternalLinks.spotifyHome),
              ),
            ],
          )
        // Everything on one row, so the card is no taller than the artwork.
        : Row(
            children: [
              Expanded(child: _TrackDetails(track: track)),
              const SizedBox(width: ChapterSpacing.xs),
              _Controls(
                track: track,
                onToggle: _toggle,
                onPrevious: () => unawaited(_skip(next: false)),
                onNext: () => unawaited(_skip(next: true)),
                onBack: () => unawaited(_jump(-SpotifyNowPlayingCard.jumpBy)),
                onForward: () => unawaited(_jump(SpotifyNowPlayingCard.jumpBy)),
              ),
            ],
          );
    return Padding(
      padding: const EdgeInsets.only(top: ChapterSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CoverThemed(
            // In the artwork's colours; with none, those of the page around it.
            coverUrl: track?.imageUrl,
            tinted: true,
            child: CoverBackdrop(
              // The artwork, blurred, behind the card.
              backdropKey: const Key('spotify-backdrop'),
              coverUrl: track?.imageUrl,
              builder: (context, {required backdrop}) => ChapterCard(
                key: const Key('spotify-card'),
                color: backdrop ? Colors.transparent : null,
                // The fill runs edge to edge, so the padding goes inside it.
                padding: EdgeInsets.zero,
                child: Stack(
                  children: [
                    if (track?.progress != null)
                      Positioned.fill(child: _ProgressFill(progress: _progress)),
                    Padding(padding: const EdgeInsets.all(ChapterSpacing.sm), child: content),
                  ],
                ),
              ),
            ),
          ),
          // Below the card, so the card stays small.
          Center(child: choose),
        ],
      ),
    );
  }
}

/// Play/Pause, a rounded square, between Previous and Next for songs, or Back
/// and Forward 15 seconds for podcast episodes and audiobook chapters.
class _Controls extends StatelessWidget {
  const _Controls({
    required this.track,
    required this.onToggle,
    required this.onPrevious,
    required this.onNext,
    required this.onBack,
    required this.onForward,
  });

  final SpotifyTrack track;
  final VoidCallback onToggle;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onBack;
  final VoidCallback onForward;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Jumping needs to know how long it is; without that, skip instead.
    final jumps = track.kind != SpotifyItemKind.track && track.length != null;
    // Compact, to leave the titles room on the row.
    const side = 28.0;
    const dense = VisualDensity.compact;
    final back = jumps
        ? IconButton(
            key: const Key('spotify-back'),
            iconSize: side,
            visualDensity: dense,
            icon: const _JumpIcon(forward: false),
            tooltip: l10n.spotifyBack15,
            onPressed: onBack,
          )
        : IconButton(
            key: const Key('spotify-previous'),
            iconSize: side,
            visualDensity: dense,
            icon: const Icon(Icons.skip_previous_rounded),
            tooltip: l10n.spotifyPrevious,
            onPressed: onPrevious,
          );
    final forward = jumps
        ? IconButton(
            key: const Key('spotify-forward'),
            iconSize: side,
            visualDensity: dense,
            icon: const _JumpIcon(forward: true),
            tooltip: l10n.spotifyForward15,
            onPressed: onForward,
          )
        : IconButton(
            key: const Key('spotify-next'),
            iconSize: side,
            visualDensity: dense,
            icon: const Icon(Icons.skip_next_rounded),
            tooltip: l10n.spotifyNext,
            onPressed: onNext,
          );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        back,
        IconButton.filled(
          key: const Key('spotify-toggle'),
          iconSize: side,
          style: IconButton.styleFrom(
            minimumSize: const Size.square(48),
            fixedSize: const Size.square(48),
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ChapterRadius.md)),
          ),
          icon: Icon(track.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
          tooltip: track.isPlaying ? l10n.spotifyPause : l10n.spotifyPlay,
          onPressed: onToggle,
        ),
        forward,
      ],
    );
  }
}

/// A round arrow with 15 in it, as players show a 15-second jump. Material has
/// no such icon.
class _JumpIcon extends StatelessWidget {
  const _JumpIcon({required this.forward});

  final bool forward;

  @override
  Widget build(BuildContext context) {
    final size = IconTheme.of(context).size ?? 24;
    final arrow = Icon(Icons.replay_rounded, size: size);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (forward) Transform.flip(flipX: true, child: arrow) else arrow,
          Padding(
            padding: EdgeInsets.only(top: size * 0.08),
            child: Text(
              '15',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: size * 0.3,
                fontWeight: FontWeight.w700,
                color: IconTheme.of(context).color,
                height: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// How much of the track has played, as the card filling up from the start.
class _ProgressFill extends StatelessWidget {
  const _ProgressFill({required this.progress});

  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    // A deeper wash of the artwork's colour over the card's own.
    final color = context.chapterColors.accent.withValues(alpha: 0.16);
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) => FractionallySizedBox(
        key: const Key('spotify-progress'),
        alignment: AlignmentDirectional.centerStart,
        widthFactor: progress.value,
        child: ColoredBox(color: color),
      ),
    );
  }
}

/// Cover art, title, artist and attribution, linking back as Spotify requires.
class _TrackDetails extends ConsumerWidget {
  const _TrackDetails({required this.track});

  final SpotifyTrack track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final url = track.url;
    return Semantics(
      button: url != null,
      hint: url == null ? null : l10n.spotifyOpenTrack,
      child: GestureDetector(
        key: const Key('spotify-track'),
        behavior: HitTestBehavior.opaque,
        onTap: url == null ? null : () => unawaited(openExternal(context, ref, Uri.parse(url))),
        child: Row(
          children: [
            _Artwork(url: track.imageUrl),
            const SizedBox(width: ChapterSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (track.artists.isNotEmpty)
                    Text(
                      track.artists.join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.bodySmall,
                    ),
                  Text(l10n.spotifyOnSpotify, style: context.textTheme.labelSmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Artwork extends StatelessWidget {
  const _Artwork({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    const fallback = Icon(Icons.music_note_outlined);
    final image = url;
    // A fixed size also keeps the timer's intrinsic layout away from the image.
    return SizedBox.square(
      dimension: 48,
      child: image == null
          ? fallback
          : ClipRRect(
              borderRadius: BorderRadius.circular(ChapterSpacing.xs),
              child: CachedNetworkImage(
                imageUrl: image,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) => fallback,
              ),
            ),
    );
  }
}

/// The reader's playlists. [onSelect] gets the one tapped; by default the
/// sheet closes with it.
class SpotifyPlaylistList extends ConsumerStatefulWidget {
  const SpotifyPlaylistList({this.onSelect, super.key});

  final void Function(SpotifyPlaylist playlist)? onSelect;

  @override
  ConsumerState<SpotifyPlaylistList> createState() => _PlaylistListState();
}

class _PlaylistListState extends ConsumerState<SpotifyPlaylistList> {
  late final Future<List<SpotifyPlaylist>> _playlists = ref.read(spotifyRemoteProvider).playlists();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FutureBuilder(
      future: _playlists,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Text(l10n.spotifyPlaylistsFailed);
        final playlists = snapshot.data;
        if (playlists == null) {
          // ListTiles with their 48 square artwork, as the list will have.
          return SkeletonPulse(
            child: Column(
              children: [
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: ChapterSpacing.sm),
                    child: Row(
                      children: [
                        const LoadingSkeleton(width: 48, height: 48, radius: ChapterSpacing.xs),
                        const SizedBox(width: ChapterSpacing.lg),
                        Expanded(
                          child: SkeletonText(style: context.textTheme.bodyLarge, widthFactor: 0.6),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        }
        if (playlists.isEmpty) return Text(l10n.spotifyPlaylistsEmpty);
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.6),
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final playlist in playlists)
                ListTile(
                  key: ValueKey('spotify-playlist-${playlist.id}'),
                  contentPadding: EdgeInsets.zero,
                  leading: _Artwork(url: playlist.imageUrl),
                  title: Text(playlist.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                  onTap: () => widget.onSelect != null
                      ? widget.onSelect!(playlist)
                      : Navigator.of(context).pop(playlist),
                ),
            ],
          ),
        );
      },
    );
  }
}
