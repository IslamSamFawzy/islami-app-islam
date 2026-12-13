import 'package:flutter/services.dart';

import '../../../../core/services/audio_player_service.dart';

/// Keeps the Quran and the radio quiet while the adhan sounds.
///
/// The adhan is played natively (`AdhanService.kt`). It takes the audio focus
/// when it starts, which pauses the player, and gives it back when it ends,
/// which resumes it. This gate covers the other direction: nothing may start
/// while the adhan is playing, whether from the app, the notification or a
/// headset. On a platform without the channel it lets everything through.
class AdhanPlaybackGate implements PlaybackGate {
  final MethodChannel _channel;

  AdhanPlaybackGate({MethodChannel channel = const MethodChannel('islami/adhan')})
      : _channel = channel;

  @override
  Future<bool> allowsPlayback() async {
    try {
      final playing = await _channel.invokeMethod<bool>('isAdhanPlaying');
      return playing != true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return true;
    }
  }
}
