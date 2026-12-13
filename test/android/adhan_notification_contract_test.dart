import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The adhan's notifications are built natively, where Flutter tests cannot
/// post them, so this holds the Kotlin to the rules that matter. The device
/// check is in docs/release (dumpsys notification on the phone).
void main() {
  const dir = 'android/app/src/main/kotlin/com/thecofounderstudio/islami';
  final service = File('$dir/AdhanService.kt').readAsStringSync();
  final reminder = File('$dir/AdhanReminderNotification.kt').readAsStringSync();

  String code(String source) => source
      .split('\n')
      .where((line) => !line.trimLeft().startsWith('//') &&
          !line.trimLeft().startsWith('*'))
      .join('\n');

  group('the adhan playback notification', () {
    final kotlin = code(service);

    test('drops down as a heads-up: not marked silent', () {
      expect(kotlin, isNot(contains('setSilent(true)')));
      expect(kotlin, contains('NotificationManager.IMPORTANCE_HIGH'));
      expect(kotlin, contains('NotificationCompat.PRIORITY_HIGH'));
    });

    test('makes no sound of its own: the channel is soundless', () {
      expect(kotlin, contains('setSound(null, null)'));
      expect(kotlin, contains('enableVibration(false)'));
      expect(kotlin, isNot(contains('.setSound(')));
    });

    test('shows in full on the lock screen, with Stop', () {
      expect(kotlin, contains('lockscreenVisibility = Notification.VISIBILITY_PUBLIC'));
      expect(kotlin, contains('.setVisibility(NotificationCompat.VISIBILITY_PUBLIC)'));
      expect(kotlin, contains('.addAction(0, "إيقاف", stopPending)'));
      expect(kotlin, contains('ACTION_STOP'));
    });

    test('posts on new v3 channels and deletes every older one', () {
      expect(kotlin, contains('"adhan_regular_v3"'));
      expect(kotlin, contains('"adhan_fajr_v3"'));
      for (final old in ['adhan_channel', 'adhan_regular_v2', 'adhan_fajr_v2']) {
        expect(kotlin, contains('"$old"'), reason: old);
      }
      expect(kotlin, contains('OLD_CHANNELS.forEach(nm::deleteNotificationChannel)'));
    });
  });

  group('the reminder when the adhan cannot play', () {
    final kotlin = code(reminder);

    test('moves to a v2 channel shown on the lock screen', () {
      expect(kotlin, contains('"adhan_reminder_v2"'));
      expect(kotlin, contains('deleteNotificationChannel(OLD_CHANNEL_ID)'));
      expect(kotlin, contains('lockscreenVisibility = Notification.VISIBILITY_PUBLIC'));
      expect(kotlin, contains('.setVisibility(NotificationCompat.VISIBILITY_PUBLIC)'));
    });

    test('keeps its sound: it is all there is to hear', () {
      expect(kotlin, contains('RingtoneManager.TYPE_NOTIFICATION'));
      expect(kotlin, contains('NotificationManager.IMPORTANCE_HIGH'));
    });
  });
}
