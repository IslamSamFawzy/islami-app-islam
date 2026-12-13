import '../entities/prayer_name.dart';
import '../entities/prayer_times.dart';

/// Finds the next upcoming prayer across the days the app knows.
abstract class NextPrayerCalculator {
  /// The first adhan prayer after [now] in [days] (today, tomorrow, … in any
  /// order), or `null` when none of them has one left: after Isha on a day
  /// whose tomorrow has not been downloaded.
  Prayer? findNext(Iterable<PrayerTimes> days, DateTime now);
}

/// [NextPrayerCalculator] that considers only the [PrayerName] prayers and
/// picks the earliest one still in the future.
class AdhanNextPrayerCalculator implements NextPrayerCalculator {
  @override
  Prayer? findNext(Iterable<PrayerTimes> days, DateTime now) {
    Prayer? next;
    for (final day in days) {
      for (final prayer in day.prayers) {
        if (PrayerName.of(prayer.name) == null) continue;
        if (!prayer.time.isAfter(now)) continue;
        if (next == null || prayer.time.isBefore(next.time)) next = prayer;
      }
    }
    return next;
  }
}
