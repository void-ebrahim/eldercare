import 'package:eldercare/core/care/care_clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Cairo calendar rolls over at UTC+2 in winter', () {
    expect(
      CareClock.today(at: DateTime.utc(2026, 12, 11, 21, 59)),
      DateTime(2026, 12, 11),
    );
    expect(
      CareClock.today(at: DateTime.utc(2026, 12, 11, 22)),
      DateTime(2026, 12, 12),
    );
  });

  test('Cairo calendar uses IANA summer offset rather than fixed UTC+2', () {
    expect(
      CareClock.today(at: DateTime.utc(2026, 7, 11, 20, 59)),
      DateTime(2026, 7, 11),
    );
    expect(
      CareClock.today(at: DateTime.utc(2026, 7, 11, 21)),
      DateTime(2026, 7, 12),
    );
  });

  test(
    'same instant has same medication day regardless of supplied offset',
    () {
      expect(
        CareClock.today(at: DateTime.parse('2026-12-11T17:30:00-05:00')),
        DateTime(2026, 12, 12),
      );
    },
  );
}
