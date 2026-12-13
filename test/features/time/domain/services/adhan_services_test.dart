import 'package:flutter_test/flutter_test.dart';
import 'package:islami/features/time/domain/entities/adhan_settings.dart';
import 'package:islami/features/time/domain/entities/prayer_name.dart';
import 'package:islami/features/time/domain/entities/prayer_times.dart';
import 'package:islami/features/time/domain/services/adhan_prayer_policy.dart';
import 'package:islami/features/time/domain/services/next_prayer_calculator.dart';

PrayerTimes _schedule(List<Prayer> prayers) => PrayerTimes(
      weekday: 'Monday',
      gregorianDate: '24 Sep',
      gregorianYear: '2026',
      hijriDate: '12 Rab',
      hijriYear: '1448',
      prayers: prayers,
    );

void main() {
  final today = DateTime.now();
  Prayer at(String name, int hour, {int dayOffset = 0}) => Prayer(
        name: name,
        time: DateTime(today.year, today.month, today.day + dayOffset, hour),
      );

  group('PrayerName', () {
    test('knows the five prayers and nothing else', () {
      expect(PrayerName.of('Fajr'), PrayerName.fajr);
      expect(PrayerName.of('Isha'), PrayerName.isha);
      expect(PrayerName.of('Sunrise'), isNull);
      expect(PrayerName.of('Midnight'), isNull);
      expect(PrayerName.values.map((p) => p.label), [
        'Fajr',
        'Dhuhr',
        'Asr',
        'Maghrib',
        'Isha',
      ]);
    });

    test('each carries the Arabic name the notification shows', () {
      expect(PrayerName.fajr.arabicLabel, 'الفجر');
      expect(PrayerName.dhuhr.arabicLabel, 'الظهر');
      expect(PrayerName.asr.arabicLabel, 'العصر');
      expect(PrayerName.maghrib.arabicLabel, 'المغرب');
      expect(PrayerName.isha.arabicLabel, 'العشاء');
    });

    test('a schedule lists them in order, with Sunrise after Fajr', () {
      expect(PrayerName.scheduleLabels, [
        'Fajr',
        'Sunrise',
        'Dhuhr',
        'Asr',
        'Maghrib',
        'Isha',
      ]);
    });
  });

  group('DefaultAdhanPrayerPolicy', () {
    final fullDay = _schedule([
      at('Fajr', 4),
      at('Sunrise', 6),
      at('Dhuhr', 12),
      at('Asr', 15),
      at('Maghrib', 18),
      at('Isha', 20),
    ]);
    final policy = DefaultAdhanPrayerPolicy();

    // Midnight, so every prayer of the day is still ahead.
    final midnight = DateTime(today.year, today.month, today.day);

    test('schedules the five prayers, skipping Sunrise', () {
      final adhans = policy.schedulesFor(
        [fullDay],
        AdhanSettings.defaults,
        now: midnight,
      );

      expect(adhans.map((a) => a.name), [
        'Fajr',
        'Dhuhr',
        'Asr',
        'Maghrib',
        'Isha',
      ]);
      expect(adhans.where((a) => a.isFajr).map((a) => a.name), ['Fajr']);
      // The notification text is Arabic, so the name in it is too.
      expect(adhans.map((a) => a.displayName), [
        'الفجر',
        'الظهر',
        'العصر',
        'المغرب',
        'العشاء',
      ]);
    });

    test('schedules only the prayers that are switched on', () {
      final adhans = policy.schedulesFor(
        [fullDay],
        AdhanSettings(
          enabled: true,
          prayers: {PrayerName.fajr, PrayerName.maghrib},
        ),
        now: midnight,
      );

      expect(adhans.map((a) => a.name), ['Fajr', 'Maghrib']);
    });

    test('schedules nothing while the master switch is off', () {
      final adhans = policy.schedulesFor(
        [fullDay],
        AdhanSettings(enabled: false, prayers: PrayerName.values.toSet()),
        now: midnight,
      );

      expect(adhans, isEmpty);
    });

    test('carries every day it is given, per prayer, in order', () {
      final tomorrow = _schedule([
        at('Fajr', 4, dayOffset: 1),
        at('Dhuhr', 12, dayOffset: 1),
      ]);

      final adhans = policy.schedulesFor(
        [fullDay, tomorrow],
        AdhanSettings.defaults,
        now: midnight,
      );

      final fajr = adhans.firstWhere((a) => a.name == 'Fajr');
      expect(fajr.times.length, 2);
      expect(fajr.times.first.isBefore(fajr.times.last), isTrue);
      expect(fajr.times.last.day, midnight.add(const Duration(days: 1)).day);
    });

    test('leaves out times that have already passed', () {
      final noon = DateTime(today.year, today.month, today.day, 13);

      final adhans = policy.schedulesFor(
        [fullDay],
        AdhanSettings.defaults,
        now: noon,
      );

      expect(adhans.map((a) => a.name), ['Asr', 'Maghrib', 'Isha']);
    });
  });

  group('AdhanNextPrayerCalculator', () {
    final calculator = AdhanNextPrayerCalculator();
    // A fixed evening, 21:30 on the last day of a month.
    final now = DateTime(2026, 9, 30, 21, 30);

    PrayerTimes dayOf(DateTime date) => _schedule([
          Prayer(name: 'Fajr', time: date.add(const Duration(hours: 4))),
          Prayer(name: 'Sunrise', time: date.add(const Duration(hours: 6))),
          Prayer(name: 'Dhuhr', time: date.add(const Duration(hours: 12))),
          Prayer(name: 'Asr', time: date.add(const Duration(hours: 15))),
          Prayer(name: 'Maghrib', time: date.add(const Duration(hours: 18))),
          Prayer(name: 'Isha', time: date.add(const Duration(hours: 19))),
        ]);

    test('picks the earliest prayer still ahead', () {
      final times = _schedule([
        Prayer(name: 'Fajr', time: now.subtract(const Duration(hours: 2))),
        Prayer(name: 'Dhuhr', time: now.add(const Duration(hours: 1))),
        Prayer(name: 'Asr', time: now.add(const Duration(hours: 4))),
      ]);

      expect(calculator.findNext([times], now)?.name, 'Dhuhr');
    });

    test('never picks Sunrise', () {
      final times = _schedule([
        Prayer(name: 'Sunrise', time: now.add(const Duration(minutes: 10))),
        Prayer(name: 'Dhuhr', time: now.add(const Duration(hours: 3))),
      ]);

      expect(calculator.findNext([times], now)?.name, 'Dhuhr');
    });

    test("after Isha it is tomorrow's Fajr", () {
      final today = dayOf(DateTime(2026, 9, 30));
      final tomorrow = dayOf(DateTime(2026, 10, 1)); // next month's first day

      final next = calculator.findNext([today, tomorrow], now);

      expect(next?.name, 'Fajr');
      expect(next?.time, DateTime(2026, 10, 1, 4));
    });

    test('the order of the days does not matter', () {
      final today = dayOf(DateTime(2026, 9, 30));
      final tomorrow = dayOf(DateTime(2026, 10, 1));

      expect(
        calculator.findNext([tomorrow, today], DateTime(2026, 9, 30, 13)),
        Prayer(name: 'Asr', time: DateTime(2026, 9, 30, 15)),
      );
    });

    test('a prayer at this very minute is already in progress', () {
      final today = dayOf(DateTime(2026, 9, 30));

      expect(
        calculator.findNext([today], DateTime(2026, 9, 30, 12))?.name,
        'Asr',
      );
    });

    test('returns null when no known day has a prayer left', () {
      expect(calculator.findNext([dayOf(DateTime(2026, 9, 30))], now), isNull);
      expect(calculator.findNext(const [], now), isNull);
    });
  });
}
