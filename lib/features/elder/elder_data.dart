import '../../core/care/care_models.dart';
import '../../core/l10n/translations.dart';

bool sameCareDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class ElderDoseEntry {
  const ElderDoseEntry(this.medication, this.schedule, this.day, this.log);
  final CareMedication medication;
  final CareSchedule schedule;
  final DateTime day;
  final CareDose? log;
}

List<ElderDoseEntry> elderDosesForDay(CareSnapshot data, DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  final entries = <ElderDoseEntry>[];
  for (final med in data.medications.where((m) => !m.archived)) {
    final start = med.startDate ?? med.createdAt;
    final end = med.endDate;
    if (start != null &&
        day.isBefore(DateTime(start.year, start.month, start.day))) {
      continue;
    }
    if (end != null && day.isAfter(DateTime(end.year, end.month, end.day))) {
      continue;
    }
    for (final schedule in med.schedules.where(
      (s) => s.weekdays.contains(day.weekday),
    )) {
      final logs = data.doses.where(
        (d) => d.scheduleId == schedule.id && sameCareDay(d.day, day),
      );
      entries.add(
        ElderDoseEntry(med, schedule, day, logs.isEmpty ? null : logs.first),
      );
    }
  }
  entries.sort((a, b) => a.schedule.time.compareTo(b.schedule.time));
  return entries;
}

String doseStatus(CareDoseStatus? status) => switch (status) {
  CareDoseStatus.taken => trf('تم تناولها', 'Taken'),
  CareDoseStatus.missed => trf('لم يتم تناولها', 'Not taken'),
  null => trf('لم تُسجل بعد', 'Not recorded'),
};

String readingName(CareReadingType type) => switch (type) {
  CareReadingType.bloodPressure => trf('ضغط الدم', 'Blood pressure'),
  CareReadingType.heartRate => trf('نبض القلب', 'Heart rate'),
  CareReadingType.bloodSugar => trf('سكر الدم', 'Blood sugar'),
  CareReadingType.weight => trf('الوزن', 'Weight'),
  CareReadingType.steps => trf('الخطوات', 'Steps'),
  CareReadingType.sleep => trf('النوم', 'Sleep'),
};
String readingUnit(CareReadingType type) => switch (type) {
  CareReadingType.bloodPressure => 'mmHg',
  CareReadingType.heartRate => 'bpm',
  CareReadingType.bloodSugar => 'mg/dL',
  CareReadingType.weight => 'kg',
  CareReadingType.steps => trf('خطوة', 'steps'),
  CareReadingType.sleep => trf('ساعة', 'hours'),
};
