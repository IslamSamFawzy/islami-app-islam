import 'package:flutter_test/flutter_test.dart';
import 'package:islami/core/presentation/playback_controller.dart';
import 'package:islami/core/services/audio_player_service.dart';

import '../../helpers/fake_audio_player_service.dart';

PlaybackItem _item(String id, String uri, {bool isFile = false}) =>
    PlaybackItem(id: id, title: 'Title $id', uri: uri, isFile: isFile);

void main() {
  late FakeAudioPlayerService audio;
  late PlaybackController controller;

  setUp(() {
    audio = FakeAudioPlayerService();
    controller = PlaybackController(
      audioPlayerService: audio,
      owner: 'radio',
    );
  });

  test('starting an item makes it this screen\'s current one', () async {
    await controller.toggle([_item('radio_1', 'stream')]);

    expect(audio.played, ['stream']);
    expect(controller.isCurrent('radio_1'), isTrue);
    expect(controller.status.currentId, 'radio_1');
    expect(controller.status.isPlaying, isTrue);
  });

  test('tapping the current item pauses it, then resumes it', () async {
    await controller.toggle([_item('radio_1', 'stream')]);

    await controller.toggle([_item('radio_1', 'stream')]);
    expect(audio.pauses, 1);
    expect(audio.played, ['stream'], reason: 'must not restart the stream');

    await controller.toggle([_item('radio_1', 'stream')]);
    expect(audio.resumes, 1);
  });

  test('tapping a different item starts that one instead', () async {
    await controller.toggle([_item('radio_1', 'one')]);
    await controller.toggle([_item('radio_2', 'two')]);

    expect(audio.played, ['one', 'two']);
    expect(controller.status.currentId, 'radio_2');
  });

  test('a queue is handed over whole, tagged, starting at the tap', () async {
    final outcome = await controller.toggle(
      [_item('1', 'a'), _item('2', 'b', isFile: true), _item('3', 'c')],
      index: 1,
    );

    expect(outcome, PlayOutcome.started);
    final queue = audio.queues.single;
    expect(queue.map((t) => t.tag), ['radio#1', 'radio#2', 'radio#3']);
    expect(queue[1].isFile, isTrue);
    expect(queue[1].title, 'Title 2');
    expect(audio.startIndexes.single, 1);
    expect(controller.status.currentId, '2');
  });

  test('the current item follows the queue as it moves on', () async {
    await controller.toggle([_item('1', 'a'), _item('2', 'b')]);
    audio.skipTo(1);

    expect(controller.status.currentId, '2');
    expect(controller.isCurrent('1'), isFalse);
  });

  test('a refusal is passed back, and nothing starts', () async {
    audio.outcome = PlayOutcome.blocked;

    final outcome = await controller.toggle([_item('1', 'a')]);

    expect(outcome, PlayOutcome.blocked);
    expect(outcome.message, contains('adhan'));
    expect(audio.queues, isEmpty);
    expect(controller.status.currentId, isEmpty);
  });

  test('the status stream follows the player', () async {
    final seen = <PlaybackStatus>[];
    controller.statusStream.listen(seen.add);

    await controller.toggle([_item('1', 'stream')]);
    await controller.togglePause();

    expect(seen.map((s) => s.currentId), ['1', '1']);
    expect(seen.map((s) => s.isPlaying), [true, false]);
  });

  test('stopWhere only stops a matching item', () async {
    await controller.toggle([_item('1/2', 'file', isFile: true)]);

    expect(await controller.stopWhere((id) => id == '9/9'), isFalse);
    expect(audio.stops, 0);

    expect(await controller.stopWhere((id) => id == '1/2'), isTrue);
    expect(audio.stops, 1);
    expect(controller.status.currentId, isEmpty);
  });

  test('only a started outcome has no message', () {
    expect(PlayOutcome.started.message, isNull);
    expect(PlayOutcome.blocked.message, isNotEmpty);
    expect(PlayOutcome.failed.message, isNotEmpty);
  });

  group('two screens sharing the one player', twoScreensGroup);
}

// The bug this design exists to prevent: one player, two screens.
void twoScreensGroup() {
  late FakeAudioPlayerService audio;
  late PlaybackController radio;
  late PlaybackController reciter;

  setUp(() {
    audio = FakeAudioPlayerService();
    radio = PlaybackController(audioPlayerService: audio, owner: 'radio');
    reciter = PlaybackController(
      audioPlayerService: audio,
      owner: 'reciter_1',
    );
  });

  test('a screen stops claiming the player once another takes it', () async {
    await radio.toggle([_item('radio_1', 'stream')]);
    expect(radio.status.isPlaying, isTrue);

    // Open a reciter and play a sura: same player, new owner.
    await reciter.toggle([_item('2', '/audio/1/2.mp3', isFile: true)]);

    expect(reciter.status.currentId, '2');
    expect(reciter.status.isPlaying, isTrue);
    // Going back to Radio must not show the station as still playing.
    expect(radio.status.currentId, isEmpty);
    expect(radio.status.isPlaying, isFalse);
    expect(radio.isCurrent('radio_1'), isFalse);
  });

  test('two reciters both have a sura 2; only one of them is playing',
      () async {
    final other = PlaybackController(
      audioPlayerService: audio,
      owner: 'reciter_7',
    );
    await reciter.toggle([_item('2', 'a')]);

    expect(reciter.isCurrent('2'), isTrue);
    expect(other.isCurrent('2'), isFalse);
  });

  test('the loser of a handover reports it through its stream', () async {
    final seen = <PlaybackStatus>[];
    radio.statusStream.listen(seen.add);

    await radio.toggle([_item('radio_1', 'stream')]);
    await reciter.toggle([_item('2', '/audio/1/2.mp3', isFile: true)]);

    expect(seen.last.currentId, isEmpty);
    expect(seen.last.isPlaying, isFalse);
  });
}
