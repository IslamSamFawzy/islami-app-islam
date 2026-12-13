import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

import '../theme/app_colors.dart';
import 'audio_player_service.dart';
import 'last_played_store.dart';

/// Starts the background player: audio_service runs [JustAudioHandler] behind
/// a media session (notification, lock screen, headset and Bluetooth buttons),
/// and every play request — from the app or from outside it — asks [gate].
///
/// Call once, before `runApp`. Recitation is speech, so the session asks for
/// focus as speech does: a call or another app's audio pauses it, and it
/// resumes when that ends.
///
/// [lastPlayed] keeps what played last, so Play with nothing loaded (the
/// system's media card, a headset after Stop) brings it back.
Future<AudioPlayerService> startBackgroundAudio({
  required PlaybackGate gate,
  required LastPlayedStore lastPlayed,
  String notificationIcon = 'drawable/ic_stat_islami',
}) async {
  final session = await AudioSession.instance;
  await session.configure(const AudioSessionConfiguration.speech());

  final handler = await AudioService.init(
    builder: () => GatedAudioHandler(JustAudioHandler(), gate: gate),
    config: AudioServiceConfig(
      androidNotificationChannelId: 'islami_playback',
      androidNotificationChannelName: 'Quran playback',
      androidNotificationChannelDescription:
          'Controls for the Quran or radio playing in the background',
      androidNotificationIcon: notificationIcon,
      // The gold accent every notification of the app uses.
      notificationColor: AppColors.primaryColor,
      // Paused audio leaves the foreground, so its notification can be
      // swiped away and the service can stop.
      androidStopForegroundOnPause: true,
    ),
  );
  final service = AudioPlayerServiceImpl(
    handler: handler,
    gate: gate,
    lastPlayed: lastPlayed,
  );
  handler.onEmptyPlay = service.resumeLast;
  return service;
}

/// Asks the [PlaybackGate] before anything starts: a notification tap, a
/// headset button or the app itself. Everything else passes straight through.
class GatedAudioHandler extends CompositeAudioHandler {
  final PlaybackGate gate;

  /// Asked when Play arrives with nothing loaded — the system's media card
  /// once the app has stopped, a headset after Stop. True when it took care
  /// of it.
  Future<bool> Function()? onEmptyPlay;

  GatedAudioHandler(super.inner, {required this.gate});

  @override
  Future<void> play() async {
    if (!await gate.allowsPlayback()) return;
    final restore = onEmptyPlay;
    if (mediaItem.value == null && restore != null && await restore()) {
      return;
    }
    await super.play();
  }

  @override
  Future<void> click([MediaButton button = MediaButton.media]) async {
    // A headset's single button toggles; only the "start" half is gated.
    if (button == MediaButton.media && !playbackState.value.playing) {
      return play();
    }
    return super.click(button);
  }
}

/// The audio_service handler around one just_audio player. A [MediaItem]'s id
/// is the track's tag; its extras hold where to play it from.
class JustAudioHandler extends BaseAudioHandler with SeekHandler {
  static const _uri = 'uri';
  static const _isFile = 'isFile';
  static const _isLive = 'isLive';

  final AudioPlayer _player;
  final List<StreamSubscription<Object?>> _subs = [];

  /// The queue changed since it was handed to the player.
  bool _queueChanged = false;

  /// A new queue is loading: the old one's index events are stale.
  bool _loading = false;

  JustAudioHandler({AudioPlayer? player}) : _player = player ?? AudioPlayer() {
    _subs
      ..add(
        _player.playbackEventStream.listen(
          (_) => _broadcast(),
          // A failed stream surfaces here; the player stops on its own.
          onError: (Object _, StackTrace _) => _broadcast(),
        ),
      )
      ..add(_player.playingStream.listen((_) => _broadcast()))
      ..add(_player.currentIndexStream.listen(_onIndex))
      ..add(_player.durationStream.listen(_onDuration))
      ..add(
        _player.processingStateStream.listen((state) {
          // The end of the queue: let the notification go.
          if (state == ProcessingState.completed) stop();
        }),
      );
  }

  static MediaItem itemFor(AudioTrack track) => MediaItem(
    id: track.tag,
    title: track.title,
    artist: track.subtitle,
    album: 'Islami',
    extras: {_uri: track.uri, _isFile: track.isFile, _isLive: track.isLive},
  );

  @override
  Future<void> updateQueue(List<MediaItem> queue) async {
    this.queue.add(List.unmodifiable(queue));
    _queueChanged = true;
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    final items = queue.value;
    if (index < 0 || index >= items.length) return;
    // Shown at once, so the notification and the screens switch before the
    // stream has loaded.
    mediaItem.add(items[index]);
    if (!_queueChanged) {
      return _player.seek(Duration.zero, index: index);
    }
    _queueChanged = false;
    _loading = true;
    try {
      await _player.setAudioSources([
        for (final item in items) _sourceFor(item),
      ], initialIndex: index);
    } finally {
      _loading = false;
    }
  }

  @override
  Future<void> play() async {
    // just_audio's play() completes only when playback stops; don't wait.
    unawaited(_player.play());
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() async {
    if (_player.hasNext) await _player.seekToNext();
  }

  @override
  Future<void> skipToPrevious() async {
    // Like any player: back to the start first, the previous track after.
    if (_player.position > const Duration(seconds: 3) || !_player.hasPrevious) {
      return _player.seek(Duration.zero);
    }
    await _player.seekToPrevious();
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    mediaItem.add(null);
    queue.add(const []);
    _queueChanged = true;
    playbackState.add(
      playbackState.value.copyWith(
        processingState: AudioProcessingState.idle,
        playing: false,
        controls: const [],
      ),
    );
    await super.stop();
  }

  AudioSource _sourceFor(MediaItem item) {
    final uri = item.extras![_uri] as String;
    return AudioSource.uri(
      item.extras![_isFile] == true ? Uri.file(uri) : Uri.parse(uri),
      tag: item,
    );
  }

  void _onIndex(int? index) {
    final items = queue.value;
    if (_loading || index == null || index >= items.length) return;
    if (mediaItem.value?.id != items[index].id) mediaItem.add(items[index]);
  }

  void _onDuration(Duration? duration) {
    final item = mediaItem.value;
    if (item == null || duration == null || item.duration == duration) return;
    mediaItem.add(item.copyWith(duration: duration));
  }

  void _broadcast() {
    // Nothing loaded (stopped): keep the idle state stop() put out.
    if (mediaItem.value == null && !_loading) return;
    final playing = _player.playing;
    final live = mediaItem.value?.extras?[_isLive] == true;
    playbackState.add(
      PlaybackState(
        controls: [
          if (!live) MediaControl.skipToPrevious,
          playing ? MediaControl.pause : MediaControl.play,
          if (!live) MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: {if (!live) MediaAction.seek, MediaAction.stop},
        androidCompactActionIndices: live ? const [0] : const [0, 1, 2],
        processingState: switch (_player.processingState) {
          ProcessingState.idle => AudioProcessingState.idle,
          ProcessingState.loading => AudioProcessingState.loading,
          ProcessingState.buffering => AudioProcessingState.buffering,
          ProcessingState.ready => AudioProcessingState.ready,
          ProcessingState.completed => AudioProcessingState.completed,
        },
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
        queueIndex: _player.currentIndex,
      ),
    );
  }

  Future<void> dispose() async {
    for (final sub in _subs) {
      await sub.cancel();
    }
    await _player.dispose();
  }
}

/// [AudioPlayerService] over an audio_service [AudioHandler]: the tags, the
/// queue and the gate live here; the handler only plays.
class AudioPlayerServiceImpl implements AudioPlayerService {
  final AudioHandler _handler;
  final PlaybackGate _gate;
  final LastPlayedStore _lastPlayed;

  final _statusController = StreamController<AudioStatus>.broadcast(sync: true);
  final List<StreamSubscription<Object?>> _subs = [];

  List<AudioTrack> _queue = const [];
  AudioStatus _status = const AudioStatus();

  /// A [playQueue] is under way: the handler may still report the old queue.
  bool _loading = false;
  int _request = 0;

  /// The handler's last state while a track of [_queue] was loaded: where
  /// it was, for [LastPlayed].
  PlaybackState? _lastState;

  /// What [_remember] last wrote.
  List<AudioTrack>? _keptQueue;
  int _keptIndex = -1;

  AudioPlayerServiceImpl({
    required AudioHandler handler,
    PlaybackGate gate = const OpenPlaybackGate(),
    LastPlayedStore? lastPlayed,
  }) : _handler = handler,
       _gate = gate,
       _lastPlayed = lastPlayed ?? MemoryLastPlayedStore() {
    _subs
      ..add(_handler.playbackState.listen((_) => _sync()))
      ..add(_handler.mediaItem.listen((_) => _sync()));
  }

  @override
  Stream<AudioStatus> get statusStream => _statusController.stream;

  @override
  AudioStatus get status => _status;

  @override
  bool get isPlaying => _status.isPlaying;

  @override
  AudioProgress get progress {
    final state = _handler.playbackState.value;
    return AudioProgress(
      position: state.position,
      buffered: state.bufferedPosition,
      duration: _handler.mediaItem.value?.duration,
    );
  }

  @override
  Stream<AudioProgress> get progressStream async* {
    yield progress;
    yield* Stream<void>.periodic(
      const Duration(milliseconds: 250),
    ).map((_) => progress).distinct();
  }

  @override
  Future<PlayOutcome> playQueue(List<AudioTrack> tracks, {int index = 0}) =>
      _play(tracks, index);

  /// Play with nothing loaded: the last queue again, where it was left.
  /// False when there is nothing to bring back.
  Future<bool> resumeLast() async {
    if (!_status.isEmpty) return false;
    final last = _lastPlayed.read();
    if (last == null) return false;
    await _play(last.tracks, last.index, from: last.position);
    return true;
  }

  Future<PlayOutcome> _play(
    List<AudioTrack> tracks,
    int index, {
    Duration from = Duration.zero,
  }) async {
    assert(index >= 0 && index < tracks.length);
    if (!await _gate.allowsPlayback()) return PlayOutcome.blocked;

    // A quicker second tap replaces this request; only the latest one
    // finishes the job.
    final request = ++_request;
    _loading = true;
    _queue = List.unmodifiable(tracks);
    // Hand the player over before the source changes, so the screen that
    // owned it sees the handover at once.
    _emit(
      AudioStatus(
        tag: tracks[index].tag,
        isPlaying: _status.isPlaying,
        isBuffering: true,
        queue: _queue,
        index: index,
      ),
    );
    try {
      await _handler.updateQueue([
        for (final track in tracks) JustAudioHandler.itemFor(track),
      ]);
      await _handler.skipToQueueItem(index);
    } catch (_) {
      if (request != _request) return PlayOutcome.started;
      _loading = false;
      await stop();
      return PlayOutcome.failed;
    }
    if (request != _request) return PlayOutcome.started;
    _loading = false;
    if (from > Duration.zero && !tracks[index].isLive) {
      await _handler.seek(from);
    }
    await _handler.play();
    _sync();
    return PlayOutcome.started;
  }

  @override
  Future<void> pause() => _handler.pause();

  @override
  Future<PlayOutcome> resume() async {
    if (_status.isEmpty) return PlayOutcome.failed;
    if (!await _gate.allowsPlayback()) return PlayOutcome.blocked;
    await _handler.play();
    return PlayOutcome.started;
  }

  @override
  Future<PlayOutcome> togglePause() async {
    if (!isPlaying) return resume();
    await pause();
    return PlayOutcome.started;
  }

  @override
  Future<void> seek(Duration position) => _handler.seek(position);

  @override
  Future<void> skipToNext() => _handler.skipToNext();

  @override
  Future<void> skipToPrevious() => _handler.skipToPrevious();

  @override
  Future<void> skipToIndex(int index) async {
    if (index < 0 || index >= _queue.length) return;
    await _handler.skipToQueueItem(index);
    if (!isPlaying) await resume();
  }

  @override
  Future<void> stop() async {
    _remember();
    _request++;
    _loading = false;
    _queue = const [];
    _emit(const AudioStatus());
    await _handler.stop();
  }

  @override
  Future<void> dispose() async {
    for (final sub in _subs) {
      await sub.cancel();
    }
    await _statusController.close();
  }

  /// Mirrors the handler into [status]. An item that is not in our queue is
  /// the old one still being reported while a new queue loads: ignored.
  void _sync() {
    final item = _handler.mediaItem.value;
    final state = _handler.playbackState.value;
    final index = item == null
        ? -1
        : _queue.indexWhere((t) => t.tag == item.id);
    if (index < 0) {
      if (_loading) return;
      // Stopped from outside the app (the notification's Stop, the end of
      // the queue) or never started.
      if (item == null || _queue.isEmpty) {
        _remember();
        _queue = const [];
        _emit(const AudioStatus());
      }
      return;
    }
    final paused = _status.isPlaying && !state.playing;
    _lastState = state;
    _emit(
      AudioStatus(
        tag: item!.id,
        isPlaying: state.playing,
        isBuffering:
            _loading ||
            state.processingState == AudioProcessingState.loading ||
            state.processingState == AudioProcessingState.buffering,
        queue: _queue,
        index: index,
      ),
    );
    // Kept when it changes what Play would bring back: another queue or
    // track, or a pause (where it stopped).
    if (paused || !identical(_queue, _keptQueue) || index != _keptIndex) {
      _remember();
    }
  }

  /// Writes what is loaded now as [LastPlayed]; nothing when nothing is.
  void _remember() {
    final state = _lastState;
    final index = _status.index;
    if (state == null || _queue.isEmpty || index < 0) return;
    _keptQueue = _queue;
    _keptIndex = index;
    // A queue played to its end starts its last track over.
    final position = state.processingState == AudioProcessingState.completed
        ? Duration.zero
        : state.position;
    unawaited(
      _lastPlayed.write(
        LastPlayed(tracks: _queue, index: index, position: position),
      ),
    );
  }

  void _emit(AudioStatus status) {
    if (status == _status) return;
    _status = status;
    if (!_statusController.isClosed) _statusController.add(status);
  }
}
