import 'package:equatable/equatable.dart';

import '../cache/json_store.dart';
import 'audio_player_service.dart';

/// The queue the player was last on, the track in it, and how far in: what
/// Play brings back when nothing is loaded (the system's media card after the
/// app has stopped, a headset's Play after Stop).
class LastPlayed extends Equatable {
  final List<AudioTrack> tracks;
  final int index;
  final Duration position;

  const LastPlayed({
    required this.tracks,
    required this.index,
    this.position = Duration.zero,
  });

  Map<String, dynamic> toJson() => {
    'index': index,
    'positionMs': position.inMilliseconds,
    'tracks': [
      for (final t in tracks)
        {
          'tag': t.tag,
          'title': t.title,
          'subtitle': t.subtitle,
          'uri': t.uri,
          'isFile': t.isFile,
          'isLive': t.isLive,
        },
    ],
  };

  /// Null for anything this version did not write, or that is damaged.
  static LastPlayed? fromJson(Map<String, dynamic> json) {
    try {
      final tracks = [
        for (final t in json['tracks'] as List)
          AudioTrack(
            tag: t['tag'] as String,
            title: t['title'] as String,
            subtitle: t['subtitle'] as String,
            uri: t['uri'] as String,
            isFile: t['isFile'] as bool,
            isLive: t['isLive'] as bool,
          ),
      ];
      final index = json['index'] as int;
      if (index < 0 || index >= tracks.length) return null;
      return LastPlayed(
        tracks: tracks,
        index: index,
        position: Duration(milliseconds: json['positionMs'] as int),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  List<Object?> get props => [tracks, index, position];
}

/// Where [LastPlayed] is kept. Reading is synchronous: Play from the system
/// can arrive as the app starts.
abstract class LastPlayedStore {
  LastPlayed? read();
  Future<void> write(LastPlayed last);
}

/// Kept in memory only: lost with the process.
class MemoryLastPlayedStore implements LastPlayedStore {
  LastPlayed? _last;

  @override
  LastPlayed? read() => _last;

  @override
  Future<void> write(LastPlayed last) async => _last = last;
}

/// Kept on the device, so it outlives the process.
class JsonLastPlayedStore implements LastPlayedStore {
  static const key = 'last_played';

  final JsonStore store;

  JsonLastPlayedStore(this.store);

  @override
  LastPlayed? read() {
    final json = store.readMap(key);
    return json.isEmpty ? null : LastPlayed.fromJson(json);
  }

  @override
  Future<void> write(LastPlayed last) => store.writeMap(key, last.toJson());
}
