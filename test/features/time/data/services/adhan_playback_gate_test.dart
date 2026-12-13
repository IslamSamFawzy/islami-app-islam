import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islami/features/time/data/services/adhan_playback_gate.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('islami/adhan');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  void adhan({required bool playing}) =>
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'isAdhanPlaying');
        return playing;
      });

  test('closed while the adhan plays', () async {
    adhan(playing: true);
    expect(await AdhanPlaybackGate().allowsPlayback(), isFalse);
  });

  test('open when it does not', () async {
    adhan(playing: false);
    expect(await AdhanPlaybackGate().allowsPlayback(), isTrue);
  });

  test('open where there is no native adhan (no channel)', () async {
    expect(await AdhanPlaybackGate().allowsPlayback(), isTrue);
  });

  test('open when the native side fails', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'ERR'),
    );
    expect(await AdhanPlaybackGate().allowsPlayback(), isTrue);
  });
}
