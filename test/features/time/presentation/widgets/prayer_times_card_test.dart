import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islami/features/time/domain/entities/prayer_times.dart';
import 'package:islami/features/time/presentation/widgets/prayer_times_card.dart';

void main() {
  final day = DateTime(2026, 9, 30);
  final times = PrayerTimes(
    weekday: 'Wednesday',
    gregorianDate: '30 Sep',
    gregorianYear: '2026',
    hijriDate: '18 Rab',
    hijriYear: '1448',
    prayers: [
      for (final (name, hour) in [('Fajr', 4), ('Dhuhr', 12), ('Isha', 19)])
        Prayer(name: name, time: day.add(Duration(hours: hour))),
    ],
  );

  Future<void> pump(WidgetTester tester, {Duration? countdown}) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PrayerTimesCard(
            prayerTimes: times,
            nextPrayerName: 'Fajr',
            countdown: countdown,
          ),
        ),
      ),
    );
  }

  testWidgets('shows the time left to the next prayer', (tester) async {
    await pump(tester, countdown: const Duration(hours: 6, minutes: 30));

    expect(find.text('Next Pray - 06:30'), findsOneWidget);
  });

  testWidgets('with its time unknown it names the prayer, never 00:00', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Next Pray - Fajr'), findsOneWidget);
    expect(find.textContaining('00:00'), findsNothing);
  });
}
