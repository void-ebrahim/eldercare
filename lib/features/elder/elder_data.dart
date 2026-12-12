import '../../core/care/care_models.dart';
import '../../core/l10n/translations.dart';

export '../../core/care/care_schedule.dart'
    show ElderDoseEntry, elderDosesForDay, sameCareDay;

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
