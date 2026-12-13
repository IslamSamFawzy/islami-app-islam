import 'package:flutter_test/flutter_test.dart';
import 'package:islami/core/cache/json_store.dart';
import 'package:islami/core/services/audio_player_service.dart';
import 'package:islami/core/services/last_played_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const last = LastPlayed(
    tracks: [
      AudioTrack(
        tag: 'reciter#7/1',
        title: 'سورة الفاتحه',
        subtitle: 'Reciter',
        uri: '/data/001.mp3',
        isFile: true,
      ),
      AudioTrack(
        tag: 'radio#1',
        title: 'Station',
        uri: 'https://x/live',
        isLive: true,
      ),
    ],
    index: 1,
    position: Duration(seconds: 75),
  );

  Future<JsonLastPlayedStore> storeWith(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    return JsonLastPlayedStore(
      JsonStore(sharedPreferences: await SharedPreferences.getInstance()),
    );
  }

  test('kept on the device, read back the same', () async {
    final store = await storeWith({});
    expect(store.read(), isNull);

    await store.write(last);

    expect(store.read(), last);
    // A fresh read of what was saved, as after the app restarts.
    final again = await storeWith({
      JsonLastPlayedStore.key: (await SharedPreferences.getInstance())
          .getString(JsonLastPlayedStore.key)!,
    });
    expect(again.read(), last);
  });

  test('anything damaged reads as nothing', () async {
    expect(
      (await storeWith({JsonLastPlayedStore.key: 'not json'})).read(),
      isNull,
    );
    expect(
      LastPlayed.fromJson({'index': 0, 'positionMs': 0, 'tracks': []}),
      isNull,
      reason: 'an index outside the queue',
    );
    expect(LastPlayed.fromJson({'index': 0, 'tracks': 'x'}), isNull);
  });
}
