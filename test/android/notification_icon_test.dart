import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islami/core/theme/app_colors.dart';

/// Every notification the app posts carries the monochrome mosque,
/// ic_stat_islami, tinted gold — never the full-colour launcher icon, which
/// Android draws in the status bar as a solid blob.
void main() {
  const kotlin = 'android/app/src/main/kotlin/com/thecofounderstudio/islami';
  const res = 'android/app/src/main/res';
  String read(String path) => File(path).readAsStringSync();

  test('the icon is what the generator makes: white on transparent, '
      'at every density', () async {
    ProcessResult result;
    try {
      result = await Process.run(
        'python',
        ['tool/notification_icon/make_notification_icon.py', '--check'],
      );
    } on ProcessException {
      markTestSkipped('python is not installed');
      return;
    }
    expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
  });

  test('every density is there', () {
    for (final density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
      expect(
        File('$res/drawable-$density/ic_stat_islami.png').existsSync(),
        isTrue,
        reason: density,
      );
    }
  });

  test('the adhan and its reminder use it, in gold', () {
    for (final file in ['AdhanService.kt', 'AdhanReminderNotification.kt']) {
      final source = read('$kotlin/$file');
      expect(source, contains('.setSmallIcon(R.drawable.ic_stat_islami)'),
          reason: file);
      expect(source, contains('R.color.notification_gold'), reason: file);
      expect(source, isNot(contains('setSmallIcon(R.mipmap')), reason: file);
    }
  });

  test('flutter_local_notifications defaults to it', () {
    expect(
      read('lib/core/services/notification_service.dart'),
      contains("AndroidInitializationSettings('@drawable/ic_stat_islami')"),
    );
  });

  test('the media notification uses it, in gold', () {
    final source = read('lib/core/services/background_audio.dart');
    expect(source, contains("'drawable/ic_stat_islami'"));
    expect(source, contains('notificationColor: AppColors.primaryColor'));
  });

  test('the gold is the app gold', () {
    final xml = read('$res/values/notification.xml');
    final hex = RegExp(r'#([0-9A-Fa-f]{6})').firstMatch(xml)!.group(1)!;
    expect(0xFF000000 | int.parse(hex, radix: 16),
        AppColors.primaryColor.toARGB32());
  });

  test('resource shrinking keeps it (found by name at run time)', () {
    expect(read('$res/raw/keep.xml'), contains('@drawable/ic_stat_islami'));
  });
}
