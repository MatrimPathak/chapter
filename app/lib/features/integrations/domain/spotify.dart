import 'package:flutter/foundation.dart';

/// `hidden` covers anything that means the row can't work right now: not
/// signed in, not configured on the server, or a failed status check.
enum SpotifyLinkState { hidden, unlinked, linked, reconnect }

@immutable
final class SpotifyStatus {
  const SpotifyStatus(this.state, {this.displayName});

  factory SpotifyStatus.fromJson(Map<String, dynamic> json) {
    if (json['available'] != true) return hidden;
    return SpotifyStatus(switch (json['state']) {
      'linked' => SpotifyLinkState.linked,
      'reconnect' => SpotifyLinkState.reconnect,
      _ => SpotifyLinkState.unlinked,
    }, displayName: json['displayName'] as String?);
  }

  static const hidden = SpotifyStatus(SpotifyLinkState.hidden);

  final SpotifyLinkState state;
  final String? displayName;
}

/// Songs skip; podcast episodes and audiobook chapters jump back and forward.
enum SpotifyItemKind { track, episode, chapter }

/// Shown while it plays. Never stored: Spotify's policy rules out keeping
/// listening data or building statistics from it.
@immutable
final class SpotifyTrack {
  const SpotifyTrack({
    required this.title,
    required this.artists,
    required this.isPlaying,
    this.imageUrl,
    this.url,
    this.position,
    this.length,
    this.kind = SpotifyItemKind.track,
  });

  factory SpotifyTrack.fromJson(Map<String, dynamic> json) => SpotifyTrack(
    title: json['title'] as String,
    artists: [for (final a in json['artists'] as List<dynamic>) a as String],
    isPlaying: json['isPlaying'] == true,
    imageUrl: json['imageUrl'] as String?,
    url: json['url'] as String?,
    // Both missing from servers older than the app.
    position: _millis(json['progressMs']),
    length: _millis(json['durationMs']),
    // Missing from servers older than the app: those are songs to the app.
    kind: switch (json['kind']) {
      'episode' => SpotifyItemKind.episode,
      'chapter' => SpotifyItemKind.chapter,
      _ => SpotifyItemKind.track,
    },
  );

  static Duration? _millis(Object? value) =>
      value is num && value >= 0 ? Duration(milliseconds: value.round()) : null;

  final String title;
  final List<String> artists;
  final bool isPlaying;
  final String? imageUrl;
  final String? url;

  /// How far in it was when Spotify was asked.
  final Duration? position;

  /// How long it is. Without it, or a [position], there is no progress to show.
  final Duration? length;

  final SpotifyItemKind kind;

  /// How much of it had played, from 0 to 1, when Spotify was asked.
  double? get progress {
    final at = position;
    final of = length;
    if (at == null || of == null || of <= Duration.zero) return null;
    return (at.inMilliseconds / of.inMilliseconds).clamp(0.0, 1.0);
  }

  SpotifyTrack withPlaying(bool playing) => SpotifyTrack(
    title: title,
    artists: artists,
    isPlaying: playing,
    imageUrl: imageUrl,
    url: url,
    position: position,
    length: length,
    kind: kind,
  );
}

/// What Spotify reports for the linked account. It can report nothing while a
/// phone plays, until the Spotify app is next opened there.
@immutable
final class SpotifyNowPlaying {
  const SpotifyNowPlaying({this.track, this.isPlaying = false});

  factory SpotifyNowPlaying.fromJson(Map<String, dynamic> json) {
    final track = json['track'];
    return SpotifyNowPlaying(
      track: track is Map<String, dynamic> ? SpotifyTrack.fromJson(track) : null,
      // Missing from servers older than the app.
      isPlaying: json['isPlaying'] == true,
    );
  }

  /// A track, podcast episode or audiobook chapter.
  final SpotifyTrack? track;

  /// With no [track], something that can't be shown is playing, such as an ad.
  final bool isPlaying;
}

@immutable
final class SpotifyPlaylist {
  const SpotifyPlaylist({required this.id, required this.name, this.imageUrl});

  factory SpotifyPlaylist.fromJson(Map<String, dynamic> json) => SpotifyPlaylist(
    id: json['id'] as String,
    name: json['name'] as String,
    imageUrl: json['imageUrl'] as String?,
  );

  final String id;
  final String name;
  final String? imageUrl;
}

enum SpotifyFailure { notLinked, reconnect, noDevice, premiumRequired, other }

final class SpotifyException implements Exception {
  const SpotifyException(this.failure);

  final SpotifyFailure failure;

  @override
  String toString() => 'SpotifyException($failure)';
}
