import 'package:equatable/equatable.dart';

/// One item the player can play: a sura from a reciter, a downloaded file or
/// a live radio stream. [tag] says who started it (see `PlaybackController`);
/// [title] and [subtitle] are what the media notification and the lock screen
/// show.
class AudioTrack extends Equatable {
  final String tag;
  final String title;
  final String subtitle;

  /// A URL to stream, or a path on disk when [isFile].
  final String uri;
  final bool isFile;

  /// A live stream: no duration, nothing to seek.
  final bool isLive;

  const AudioTrack({
    required this.tag,
    required this.title,
    required this.uri,
    this.subtitle = '',
    this.isFile = false,
    this.isLive = false,
  });

  @override
  List<Object?> get props => [tag, title, subtitle, uri, isFile, isLive];
}

/// What the one app-wide player is on: the tag of the track that is loaded,
/// whether it is playing rather than paused, and the queue around it.
class AudioStatus extends Equatable {
  /// Empty when nothing is loaded.
  final String tag;

  final bool isPlaying;

  /// Loading or buffering: the track is not making sound yet.
  final bool isBuffering;

  final List<AudioTrack> queue;

  /// Where [tag] sits in [queue]; -1 when nothing is loaded.
  final int index;

  const AudioStatus({
    this.tag = '',
    this.isPlaying = false,
    this.isBuffering = false,
    this.queue = const [],
    this.index = -1,
  });

  bool get isEmpty => tag.isEmpty;

  /// The track that is loaded, when it is in the queue.
  AudioTrack? get track =>
      index >= 0 && index < queue.length ? queue[index] : null;

  bool get hasNext => index >= 0 && index < queue.length - 1;

  bool get hasPrevious => index > 0;

  @override
  List<Object?> get props => [tag, isPlaying, isBuffering, queue, index];
}

/// Where the loaded track is. [duration] is null for a live stream or before
/// the track has loaded.
class AudioProgress extends Equatable {
  final Duration position;
  final Duration buffered;
  final Duration? duration;

  const AudioProgress({
    this.position = Duration.zero,
    this.buffered = Duration.zero,
    this.duration,
  });

  @override
  List<Object?> get props => [position, buffered, duration];
}

/// The answer to a request to play.
enum PlayOutcome {
  started,

  /// Something that must not be talked over holds the audio (the adhan).
  blocked,

  /// The source could not be loaded (no connection, a broken file).
  failed,
}

/// Whether the player may make sound right now. The adhan implements it: the
/// Quran never plays over it. Every way of starting playback asks — a tap in
/// the app, the notification, a headset button.
abstract class PlaybackGate {
  Future<bool> allowsPlayback();
}

/// A gate that is always open, for an app (or a test) with nothing to yield to.
class OpenPlaybackGate implements PlaybackGate {
  const OpenPlaybackGate();

  @override
  Future<bool> allowsPlayback() async => true;
}

/// App-wide audio playback (radio streams and reciters, streamed or offline),
/// which keeps playing in the background with a media notification.
///
/// There is one player, so there is one owner: every track carries a tag
/// naming who started it, and [status] tells anyone who asks whether the
/// audio is still theirs. The plugins' types stay behind this contract.
abstract class AudioPlayerService {
  /// Every change of what is loaded and whether it is playing. Synchronous,
  /// so a screen sees a handover in the same turn it happens.
  Stream<AudioStatus> get statusStream;

  /// What is loaded right now.
  AudioStatus get status;

  /// Whether audio is playing (as opposed to paused or stopped).
  bool get isPlaying;

  /// Where the loaded track is, now.
  AudioProgress get progress;

  /// [progress] a few times a second, for as long as someone listens.
  Stream<AudioProgress> get progressStream;

  /// Replaces whatever is loaded with [tracks] and plays from [index]. The
  /// queue then moves on by itself, and the notification can skip through it.
  Future<PlayOutcome> playQueue(List<AudioTrack> tracks, {int index = 0});

  Future<void> pause();

  /// Resumes what is paused, unless the [PlaybackGate] says no.
  Future<PlayOutcome> resume();

  /// Pauses what is playing, or resumes what is paused.
  Future<PlayOutcome> togglePause();

  Future<void> seek(Duration position);

  Future<void> skipToNext();

  Future<void> skipToPrevious();

  /// Plays the queue's track at [index].
  Future<void> skipToIndex(int index);

  /// Stops playback, empties the queue and gives up the tag.
  Future<void> stop();

  Future<void> dispose();
}
