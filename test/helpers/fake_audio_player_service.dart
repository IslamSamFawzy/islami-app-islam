import 'dart:async';

import 'package:islami/core/services/audio_player_service.dart';

/// Behaves like the real service as far as screens can tell: one queue at a
/// time, starting something new takes the player over, and the status stream
/// is synchronous.
class FakeAudioPlayerService implements AudioPlayerService {
  final _controller = StreamController<AudioStatus>.broadcast(sync: true);

  /// Every queue handed to [playQueue], in order.
  final List<List<AudioTrack>> queues = [];
  final List<int> startIndexes = [];
  final List<Duration> seeks = [];
  AudioStatus _status = const AudioStatus();
  int pauses = 0;
  int resumes = 0;
  int stops = 0;
  int nexts = 0;
  int previouses = 0;

  /// What the next play or resume answers; anything but started leaves the
  /// player as it was.
  PlayOutcome outcome = PlayOutcome.started;

  /// The uri of every track that was started, in order.
  List<String> get played => [
        for (var i = 0; i < queues.length; i++) queues[i][startIndexes[i]].uri,
      ];

  @override
  Stream<AudioStatus> get statusStream => _controller.stream;
  @override
  AudioStatus get status => _status;
  @override
  bool get isPlaying => _status.isPlaying;
  @override
  AudioProgress get progress => const AudioProgress();
  @override
  Stream<AudioProgress> get progressStream => const Stream.empty();

  @override
  Future<PlayOutcome> playQueue(List<AudioTrack> tracks, {int index = 0}) async {
    if (outcome != PlayOutcome.started) return outcome;
    queues.add(tracks);
    startIndexes.add(index);
    _emit(AudioStatus(
      tag: tracks[index].tag,
      isPlaying: true,
      queue: tracks,
      index: index,
    ));
    return PlayOutcome.started;
  }

  @override
  Future<void> pause() async {
    pauses++;
    _emit(_copy(isPlaying: false));
  }

  @override
  Future<PlayOutcome> resume() async {
    if (outcome != PlayOutcome.started) return outcome;
    resumes++;
    _emit(_copy(isPlaying: true));
    return PlayOutcome.started;
  }

  @override
  Future<PlayOutcome> togglePause() async {
    if (!isPlaying) return resume();
    await pause();
    return PlayOutcome.started;
  }

  @override
  Future<void> seek(Duration position) async => seeks.add(position);

  @override
  Future<void> skipToNext() async {
    nexts++;
    if (_status.hasNext) skipTo(_status.index + 1);
  }

  @override
  Future<void> skipToPrevious() async {
    previouses++;
    if (_status.hasPrevious) skipTo(_status.index - 1);
  }

  @override
  Future<void> skipToIndex(int index) async => skipTo(index);

  /// The queue moving on by itself (a track ended, the notification skipped).
  void skipTo(int index) => _emit(AudioStatus(
        tag: _status.queue[index].tag,
        isPlaying: true,
        queue: _status.queue,
        index: index,
      ));

  @override
  Future<void> stop() async {
    stops++;
    _emit(const AudioStatus());
  }

  @override
  Future<void> dispose() async => _controller.close();

  AudioStatus _copy({required bool isPlaying}) => AudioStatus(
        tag: _status.tag,
        isPlaying: isPlaying,
        queue: _status.queue,
        index: _status.index,
      );

  void _emit(AudioStatus status) {
    _status = status;
    _controller.add(status);
  }
}
