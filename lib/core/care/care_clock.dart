import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

/// Medication calendar days follow the same Africa/Cairo rule as the database.
/// Return a civil date: do not convert this result to UTC when serializing it.
class CareClock {
  CareClock._();

  static final _cairo = _loadCairo();

  static timezone.Location _loadCairo() {
    timezone_data.initializeTimeZones();
    return timezone.getLocation('Africa/Cairo');
  }

  static DateTime today({DateTime? at}) {
    final cairo = timezone.TZDateTime.from(at ?? DateTime.now(), _cairo);
    return DateTime(cairo.year, cairo.month, cairo.day);
  }
}
