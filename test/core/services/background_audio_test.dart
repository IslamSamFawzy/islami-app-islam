import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islami/core/services/audio_player_service.dart';
import 'package:islami/core/services/background_audio.dart';
import 'package:islami/core/services/last_played_store.dart';

/// A stand-in for the just_audio handler: it plays nothing, but reports
/// through the same subjects the real one does.
class _FakeHandler extends BaseAudioHandler {
  int plays = 0;
  int pauses = 0;
  int stops = 0;
  int loads = 0;
  final seeks = <Duration>[];

  /// When set, the next load waits for it (and throws what it throws).
  Completer<void>? holdLoad;
  bool failLoad = false;

  @override
  Future<void> updateQueue(List<MediaItem> queue) async =>
      this.queue.add(queue);

  @override
  Future<void> skipToQueueItem(int index) async {
    loads++;
    final hold = holdLoad;
    holdLoad = null;
    if (hold != null) await hold.future;
    if (failLoad) throw Exception('no connection');
    moveTo(index);
  }

  /// The queue moving on by itself, or from the notification.
  void moveTo(int index) {
    mediaItem.add(queue.value[index]);
    playbackState.add(
      playbackState.value.copyWith(
        queueIndex: index,
        processingState: AudioProcessingState.ready,
      ),
    );
  }

  @override
  Future<void> seek(Duration position) async => seeks.add(position);

  @override
  Future<void> play() async {
    plays++;
    playbackState.add(playbackState.value.copyWith(playing: true));
  }

  @override
  Future<void> pause() async {
    pauses++;
    playbackState.add(playbackState.value.copyWith(playing: false));
  }

  @override
  Future<void> stop() async {
    stops++;
    mediaItem.add(null);
    playbackState.add(
      playbackState.value.copyWith(
        playing: false,
        processingState: AudioProcessingState.idle,
      ),
    );
  }
}

class _Gate implements PlaybackGate {
  bool adhanPlaying = false;

  @override
  Future<bool> allowsPlayback() async => !adhanPlaying;
}

AudioTrack _track(String tag, {bool live = false}) =>
    AudioTrack(tag: tag, title: tag, uri: 'https://x/$tag.mp3', isLive: live);

final _suras = [_track('r#1'), _track('r#2'), _track('r#3')];

void main() {
  late _FakeHandler handler;
  late _Gate gate;
  late AudioPlayerServiceImpl service;
  late MemoryLastPlayedStore lastPlayed;

  setUp(() {
    handler = _FakeHandler();
    gate = _Gate();
    lastPlayed = MemoryLastPlayedStore();
    service = AudioPlayerServiceImpl(
      handler: handler,
      gate: gate,
      lastPlayed: lastPlayed,
    );
  });

  tearDown(() => service.dispose());

  test('playing a queue hands the player over at once, then plays', () async {
    final seen = <AudioStatus>[];
    service.statusStream.listen(seen.add);

    final outcome = await service.playQueue(_suras, index: 1);

    expect(outcome, PlayOutcome.started);
    // The first thing anyone hears about is the takeover, before loading.
    expect(seen.first.tag, 'r#2');
    expect(seen.first.isBuffering, isTrue);
    expect(service.status.tag, 'r#2');
    expect(service.status.index, 1);
    expect(service.status.isPlaying, isTrue);
    expect(service.status.isBuffering, isFalse);
    expect(service.status.hasNext, isTrue);
    expect(service.status.hasPrevious, isTrue);
    expect(handler.queue.value.map((i) => i.id), ['r#1', 'r#2', 'r#3']);
    expect(handler.plays, 1);
  });

  test('the media item carries what the notification shows and plays', () {
    const track = AudioTrack(
      tag: 'downloads#1/2',
      title: 'سورة البقرة',
      subtitle: 'Reciter',
      uri: '/data/2.mp3',
      isFile: true,
    );
    final item = JustAudioHandler.itemFor(track);

    expect(item.id, 'downloads#1/2');
    expect(item.title, 'سورة البقرة');
    expect(item.artist, 'Reciter');
    expect(item.extras, {
      'uri': '/data/2.mp3',
      'isFile': true,
      'isLive': false,
    });
  });

  group('the adhan wins', () {
    test('nothing starts while it plays', () async {
      gate.adhanPlaying = true;

      final outcome = await service.playQueue(_suras);

      expect(outcome, PlayOutcome.blocked);
      expect(handler.loads, 0);
      expect(handler.plays, 0);
      expect(service.status.isEmpty, isTrue);
    });

    test('a paused sura does not resume over it', () async {
      await service.playQueue(_suras);
      await service.pause();
      gate.adhanPlaying = true;

      expect(await service.resume(), PlayOutcome.blocked);
      expect(await service.togglePause(), PlayOutcome.blocked);
      expect(handler.plays, 1);
      expect(service.isPlaying, isFalse);

      gate.adhanPlaying = false; // the adhan has ended
      expect(await service.resume(), PlayOutcome.started);
      expect(service.isPlaying, isTrue);
    });

    test('the notification and headset are gated too', () async {
      final gated = GatedAudioHandler(handler, gate: gate);
      gate.adhanPlaying = true;

      await gated.play();
      await gated.click();
      expect(handler.plays, 0);

      gate.adhanPlaying = false;
      await gated.click();
      expect(handler.plays, 1);
      // Pausing is never gated.
      await gated.click();
      expect(handler.pauses, 1);
    });
  });

  test('the queue moving on (a sura ended, Next on the notification) '
      'moves the tag', () async {
    await service.playQueue(_suras);

    handler.moveTo(2);
    await Future<void>.delayed(Duration.zero); // the subjects deliver async

    expect(service.status.tag, 'r#3');
    expect(service.status.index, 2);
    expect(service.status.hasNext, isFalse);
  });

  test('stopped from outside the app: the status empties', () async {
    await service.playQueue(_suras);

    await handler.stop(); // the notification's Stop, or the queue ended

    expect(service.status, const AudioStatus());
  });

  test('stop empties the queue and stops the handler', () async {
    await service.playQueue(_suras);
    await service.stop();

    expect(service.status.isEmpty, isTrue);
    expect(service.status.queue, isEmpty);
    expect(handler.stops, 1);
  });

  test('a source that will not load fails cleanly', () async {
    handler.failLoad = true;

    final outcome = await service.playQueue(_suras);

    expect(outcome, PlayOutcome.failed);
    expect(service.status.isEmpty, isTrue);
    expect(handler.stops, 1);
    expect(handler.plays, 0);
  });

  test('the old queue reporting in while a new one loads is ignored', () async {
    await service.playQueue([_track('radio#a', live: true)]);
    final hold = Completer<void>();
    handler.holdLoad = hold;

    final pending = service.playQueue(_suras, index: 1);
    await Future<void>.delayed(Duration.zero);
    // The old station pauses as the new source replaces it.
    handler.playbackState.add(
      handler.playbackState.value.copyWith(playing: false),
    );
    expect(service.status.tag, 'r#2');

    hold.complete();
    await pending;
    expect(service.status.tag, 'r#2');
  });

  test('a quicker second tap wins over a slow first one', () async {
    final slow = Completer<void>();
    handler.holdLoad = slow;
    final first = service.playQueue([_track('radio#a', live: true)]);
    await Future<void>.delayed(Duration.zero);

    await service.playQueue(_suras, index: 2);
    slow.completeError(Exception('interrupted'));

    expect(await first, PlayOutcome.started);
    expect(service.status.tag, 'r#3');
    expect(handler.stops, 0, reason: 'the first tap must not stop the second');
  });

  test('progress reads the position and the duration', () async {
    await service.playQueue(_suras);
    handler.mediaItem.add(
      handler.mediaItem.value!.copyWith(duration: const Duration(minutes: 3)),
    );
    handler.playbackState.add(
      handler.playbackState.value.copyWith(
        playing: false,
        updatePosition: const Duration(seconds: 42),
        bufferedPosition: const Duration(seconds: 90),
      ),
    );

    expect(
      service.progress,
      const AudioProgress(
        position: Duration(seconds: 42),
        buffered: Duration(seconds: 90),
        duration: Duration(minutes: 3),
      ),
    );
  });

  group('Play with nothing loaded brings back what played last', () {
    /// The handler as startBackgroundAudio wires it.
    GatedAudioHandler wired() =>
        GatedAudioHandler(handler, gate: gate)
          ..onEmptyPlay = service.resumeLast;

    /// Paused [at] into the track that is loaded.
    Future<void> pauseAt(Duration at) async {
      handler.playbackState.add(
        handler.playbackState.value.copyWith(
          playing: false,
          updatePosition: at,
        ),
      );
      await Future<void>.delayed(Duration.zero);
    }

    test(
      'the system media card after the app stopped: same sura, same place',
      () async {
        await service.playQueue(_suras, index: 1);
        await pauseAt(const Duration(seconds: 42));
        await handler.stop(); // the notification's Stop
        await Future<void>.delayed(Duration.zero);
        expect(service.status.isEmpty, isTrue);

        await wired().play();

        expect(service.status.tag, 'r#2');
        expect(service.status.queue, _suras);
        expect(service.status.isPlaying, isTrue);
        expect(handler.seeks, [const Duration(seconds: 42)]);
        expect(handler.plays, 2);
      },
    );

    test('a headset after Stop in the app does the same', () async {
      await service.playQueue(_suras, index: 2);
      await service.stop();

      await wired().click();

      expect(service.status.tag, 'r#3');
      expect(service.status.isPlaying, isTrue);
    });

    test('the track the queue moved on to is the one kept', () async {
      await service.playQueue(_suras);
      handler.moveTo(1);
      await Future<void>.delayed(Duration.zero);

      expect(lastPlayed.read()!.index, 1);
    });

    test('a queue played to its end starts its last track over', () async {
      await service.playQueue(_suras, index: 2);
      handler.playbackState.add(
        handler.playbackState.value.copyWith(
          updatePosition: const Duration(minutes: 5),
          processingState: AudioProcessingState.completed,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await handler.stop();
      await Future<void>.delayed(Duration.zero);

      expect(lastPlayed.read(), LastPlayed(tracks: _suras, index: 2));
    });

    test('a station comes back live, not at a position', () async {
      final radio = [_track('radio#a', live: true)];
      await service.playQueue(radio);
      await pauseAt(const Duration(minutes: 3));
      await service.stop();

      await wired().play();

      expect(service.status.tag, 'radio#a');
      expect(handler.seeks, isEmpty);
    });

    test('the adhan stops it like any other start', () async {
      await service.playQueue(_suras);
      await service.stop();
      gate.adhanPlaying = true;

      await wired().play();

      expect(handler.loads, 1);
      expect(service.status.isEmpty, isTrue);
    });

    test('nothing kept: Play goes to the player as before', () async {
      expect(await service.resumeLast(), isFalse);

      await wired().play();
      expect(handler.loads, 0);
      expect(handler.plays, 1);
    });

    test('something loaded: Play just plays', () async {
      await service.playQueue(_suras);
      await service.pause();

      await wired().play();

      expect(handler.loads, 1);
      expect(handler.plays, 2);
    });
  });
}
