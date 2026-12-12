import 'care_models.dart';

bool sameCareDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class ElderDoseEntry {
  const ElderDoseEntry(this.medication, this.schedule, this.day, this.log);
  final CareMedication medication;
  final CareSchedule schedule;
  final DateTime day;
  final CareDose? log;
}

/// Uses the treatment dates and weekdays recorded in the medication schedule.
/// A missing log is unrecorded; it does not establish a missed or overdue dose.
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
        (d) =>
            d.medicationId == med.id &&
            d.scheduleId == schedule.id &&
            sameCareDay(d.day, day),
      );
      entries.add(
        ElderDoseEntry(med, schedule, day, logs.isEmpty ? null : logs.first),
      );
    }
  }
  entries.sort((a, b) => a.schedule.time.compareTo(b.schedule.time));
  return entries;
}
