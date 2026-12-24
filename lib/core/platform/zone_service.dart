import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// UTC offsets with daylight saving. `tzName == null` means the device zone.
class ZoneService {
  static bool _ready = false;
  static void ensure() {
    if (_ready) return;
    tzdata.initializeTimeZones();
    _ready = true;
  }

  static Duration offsetAt(String? tzName, DateTime day) {
    if (tzName == null) {
      return DateTime(day.year, day.month, day.day, 12).timeZoneOffset;
    }
    ensure();
    try {
      final loc = tz.getLocation(tzName);
      final noonUtc = DateTime.utc(day.year, day.month, day.day, 12);
      return tz.TZDateTime.from(noonUtc, loc).timeZoneOffset;
    } catch (_) {
      return DateTime(day.year, day.month, day.day, 12).timeZoneOffset;
    }
  }
}
