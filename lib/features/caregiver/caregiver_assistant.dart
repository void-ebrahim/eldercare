import '../../core/care/care_clock.dart';
import '../../core/care/care_models.dart';
import '../../core/l10n/translations.dart';

/// A local, read-only assistant. It only formats facts already present in the
/// currently authorized CareSnapshot; it does not infer a diagnosis or write data.
class CaregiverAssistant {
  const CaregiverAssistant._();

  static const suggestedQuestions = [
    ('ملخص الحالة', 'Give me a summary'),
    ('جرعات اليوم', "Today's medication doses"),
    ('آخر قياس', 'Latest recorded reading'),
    ('التنبيهات المفتوحة', 'Open alerts'),
    ('آخر موقع مسجل', 'Last saved location'),
  ];

  static String answer({
    required String question,
    required CarePerson elder,
    required CareSnapshot snapshot,
  }) {
    final text = normalizeQuestion(question);
    if (_hasAny(text, const [
      'دواء',
      'ادويه',
      'جرع',
      'medication',
      'medicine',
      'dose',
      'meds',
    ])) {
      return _medicationAnswer(snapshot, elder);
    }
    if (_hasAny(text, const [
      'قياس',
      'قراءة',
      'الضغط',
      'ضغط',
      'سكر',
      'نبض',
      'الوزن',
      'الخطوات',
      'النوم',
      'reading',
      'readings',
      'blood pressure',
      'blood sugar',
      'heart rate',
      'health measurement',
    ])) {
      return _readingAnswer(snapshot, text, elder);
    }
    if (_hasAny(text, const [
      'تنبيه',
      'تنبيهات',
      'انذار',
      'استغاثه',
      'طوارئ',
      'alerts',
      'alert',
      'sos',
      'emergency',
    ])) {
      return _alertAnswer(snapshot, elder);
    }
    if (_hasAny(text, const [
      'موقع',
      'المكان',
      'احداثيات',
      'location',
      'where',
      'gps',
    ])) {
      return _locationAnswer(snapshot, elder);
    }
    if (_hasAny(text, const [
      'ملخص',
      'الحاله',
      'summary',
      'overview',
      'status',
    ])) {
      return _summaryAnswer(snapshot, elder);
    }
    return trf(
      'أقدر ألخّص البيانات المسجّلة فقط: جرعات اليوم، آخر قياس، التنبيهات المفتوحة، وآخر موقع محفوظ. لا أقدّم تشخيصًا أو نصيحة لتغيير دواء.',
      'I can only summarize saved information: today’s doses, the latest reading, open alerts, and the last saved location. I cannot diagnose or recommend medication changes.',
    );
  }

  static String _medicationAnswer(CareSnapshot snapshot, CarePerson elder) {
    final today = CareClock.today();
    final entries = <_DoseEntry>[];
    for (final medication in snapshot.medications.where((m) => !m.archived)) {
      final start = medication.startDate ?? medication.createdAt;
      if (start != null && _dateOnly(start).isAfter(today)) continue;
      final end = medication.endDate;
      if (end != null && _dateOnly(end).isBefore(today)) continue;
      for (final schedule in medication.schedules.where(
        (s) => s.weekdays.contains(today.weekday),
      )) {
        CareDose? dose;
        for (final record in snapshot.doses) {
          if (record.scheduleId == schedule.id && _sameDay(record.day, today)) {
            dose = record;
            break;
          }
        }
        entries.add(_DoseEntry(medication, schedule.time, dose?.status));
      }
    }
    entries.sort((a, b) => a.time.compareTo(b.time));
    if (entries.isEmpty) {
      return trf(
        'مافيش جرعات مجدولة ومسجلة لـ${elder.fullName} النهارده حسب جدول الأدوية الحالي.',
        'There are no doses scheduled for ${elder.fullName} today in the saved medication schedule.',
      );
    }
    final taken = entries.where((e) => e.status == CareDoseStatus.taken).length;
    final notTaken = entries
        .where((e) => e.status == CareDoseStatus.missed)
        .length;
    final unrecorded = entries.where((e) => e.status == null).length;
    final lines = entries
        .map((entry) {
          final state = switch (entry.status) {
            CareDoseStatus.taken => trf(
              'تم تسجيل تناولها',
              'Recorded as taken',
            ),
            CareDoseStatus.missed => trf(
              'تم تسجيل عدم تناولها',
              'Recorded as not taken',
            ),
            null => trf('لم تُسجّل بعد', 'Not recorded yet'),
          };
          return '• ${entry.time} — ${entry.medication.name} (${entry.medication.dosage}): $state';
        })
        .join('\n');
    return trf(
      'جرعات ${elder.fullName} المجدولة اليوم: ${entries.length}. المسجّل تناولها: $taken، المسجّل عدم تناولها: $notTaken، وغير المسجّل بعد: $unrecorded.\n$lines\n\nالحالة تعكس السجل المحفوظ؛ الجرعة غير المسجلة لا تعني تلقائيًا أنها فائتة.',
      'Doses scheduled for ${elder.fullName} today: ${entries.length}. Recorded taken: $taken; recorded not taken: $notTaken; not recorded yet: $unrecorded.\n$lines\n\nThese states reflect saved records. An unrecorded dose is not automatically considered missed.',
    );
  }

  static String _readingAnswer(
    CareSnapshot snapshot,
    String question,
    CarePerson elder,
  ) {
    final requestedType = _readingType(question);
    final readings =
        snapshot.readings
            .where(
              (reading) =>
                  requestedType == null || reading.type == requestedType,
            )
            .toList()
          ..sort((a, b) => b.measuredAt.compareTo(a.measuredAt));
    if (readings.isEmpty) {
      final typeLabel = requestedType == null
          ? ''
          : '${_readingName(requestedType)} ';
      return trf(
        'مافيش ${typeLabel}مسجلة لـ${elder.fullName} في البيانات المتاحة.',
        'There is no saved ${typeLabel}reading for ${elder.fullName} in the available records.',
      );
    }
    final reading = readings.first;
    final value =
        '${_number(reading.value)}'
                '${reading.secondaryValue == null ? '' : '/${_number(reading.secondaryValue!)}'} ${reading.unit}'
            .trim();
    return trf(
      'آخر ${_readingName(reading.type)} مسجّل لـ${elder.fullName}: $value، بتاريخ ${_dateTime(reading.measuredAt)}. القياس مُدخل يدويًا ولا يمثّل تشخيصًا.',
      'Latest recorded ${_readingName(reading.type)} for ${elder.fullName}: $value, entered ${_dateTime(reading.measuredAt)}. This is a manual record, not a diagnosis.',
    );
  }

  static String _alertAnswer(CareSnapshot snapshot, CarePerson elder) {
    final alerts = snapshot.alerts.where((a) => !a.resolved).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (alerts.isEmpty) {
      return trf(
        'مافيش تنبيهات مفتوحة مسجلة لـ${elder.fullName} حاليًا.',
        'There are no saved open alerts for ${elder.fullName}.',
      );
    }
    final items = alerts
        .take(5)
        .map((alert) {
          final kind = _alertName(alert.kind);
          final message = alert.message.trim();
          final detail = message.isEmpty ? kind : '$kind — ${_short(message)}';
          return '• $detail (${_dateTime(alert.createdAt)})';
        })
        .join('\n');
    final more = alerts.length > 5
        ? trf(
            '\nوتوجد ${alerts.length - 5} تنبيهات أخرى.',
            '\nAnd ${alerts.length - 5} more alerts.',
          )
        : '';
    return trf(
      'التنبيهات المفتوحة المسجلة لـ${elder.fullName}: ${alerts.length}.\n$items$more',
      'Saved open alerts for ${elder.fullName}: ${alerts.length}.\n$items$more',
    );
  }

  static String _locationAnswer(CareSnapshot snapshot, CarePerson elder) {
    final location = snapshot.latestLocation;
    if (location == null) {
      return trf(
        'مافيش موقع محفوظ لـ${elder.fullName} في البيانات المتاحة.',
        'There is no saved location for ${elder.fullName} in the available records.',
      );
    }
    final accuracy = location.accuracy == null
        ? ''
        : trf(
            '، دقة GPS المعلنة ${_number(location.accuracy!)} متر',
            ', reported GPS accuracy ${_number(location.accuracy!)} m',
          );
    return trf(
      'آخر موقع محفوظ لـ${elder.fullName}: ${location.latitude.toStringAsFixed(5)}, ${location.longitude.toStringAsFixed(5)}، وقت تسجيله ${_dateTime(location.capturedAt)}$accuracy. ده آخر موقع مُسجّل، مش تتبّع مباشر.',
      'Last saved location for ${elder.fullName}: ${location.latitude.toStringAsFixed(5)}, ${location.longitude.toStringAsFixed(5)}, captured ${_dateTime(location.capturedAt)}$accuracy. This is the last saved point, not live tracking.',
    );
  }

  static String _summaryAnswer(CareSnapshot snapshot, CarePerson elder) {
    final today = CareClock.today();
    final medications = snapshot.medications.where((medication) {
      if (medication.archived) return false;
      final start = medication.startDate ?? medication.createdAt;
      if (start != null && _dateOnly(start).isAfter(today)) return false;
      final end = medication.endDate;
      return end == null || !_dateOnly(end).isBefore(today);
    }).length;
    final activeAlerts = snapshot.alerts.where((a) => !a.resolved).length;
    final latestReading = snapshot.readings.toList()
      ..sort((a, b) => b.measuredAt.compareTo(a.measuredAt));
    final readingSummary = latestReading.isEmpty
        ? trf('لا توجد قياسات مسجلة', 'no readings recorded')
        : '${_readingName(latestReading.first.type)} ${_number(latestReading.first.value)} ${latestReading.first.unit} (${_dateTime(latestReading.first.measuredAt)})';
    final location = snapshot.latestLocation == null
        ? trf('لا يوجد موقع محفوظ', 'no location saved')
        : trf(
            'آخر موقع محفوظ ${_dateTime(snapshot.latestLocation!.capturedAt)}',
            'last location saved ${_dateTime(snapshot.latestLocation!.capturedAt)}',
          );
    return trf(
      'ملخص السجلات المتاحة لـ${elder.fullName}: $medications أدوية نشطة، ${snapshot.readings.length} قياسات مسجلة، و$activeAlerts تنبيهات مفتوحة. أحدث قياس: $readingSummary. $location. الملخص يعرض السجلات فقط ولا يقيّم الحالة طبيًا.',
      'Saved-record summary for ${elder.fullName}: $medications active medications, ${snapshot.readings.length} recorded readings, and $activeAlerts open alerts. Latest reading: $readingSummary. $location. This summarizes records and does not assess the person medically.',
    );
  }

  static CareReadingType? _readingType(String question) {
    if (_hasAny(question, const ['ضغط', 'blood pressure'])) {
      return CareReadingType.bloodPressure;
    }
    if (_hasAny(question, const ['سكر', 'blood sugar', 'glucose'])) {
      return CareReadingType.bloodSugar;
    }
    if (_hasAny(question, const ['نبض', 'heart rate', 'pulse'])) {
      return CareReadingType.heartRate;
    }
    if (_hasAny(question, const ['وزن', 'weight']))
      return CareReadingType.weight;
    if (_hasAny(question, const ['خطوات', 'steps']))
      return CareReadingType.steps;
    if (_hasAny(question, const ['نوم', 'sleep'])) return CareReadingType.sleep;
    return null;
  }

  static String _readingName(CareReadingType type) => switch (type) {
    CareReadingType.bloodPressure => trf('ضغط الدم', 'blood pressure'),
    CareReadingType.heartRate => trf('نبض القلب', 'heart rate'),
    CareReadingType.bloodSugar => trf('سكر الدم', 'blood sugar'),
    CareReadingType.weight => trf('الوزن', 'weight'),
    CareReadingType.steps => trf('الخطوات', 'steps'),
    CareReadingType.sleep => trf('النوم', 'sleep'),
  };

  static String _alertName(CareAlertKind kind) => switch (kind) {
    CareAlertKind.sos => trf('طلب مساعدة', 'Help request'),
    CareAlertKind.fall => trf('تنبيه سقوط مسجل', 'Recorded fall alert'),
    CareAlertKind.safeZoneExit => trf(
      'الخروج من المنطقة الآمنة',
      'Safe-zone exit',
    ),
    CareAlertKind.medicationMissed => trf(
      'تنبيه دواء مسجل',
      'Recorded medication alert',
    ),
  };

  static String normalizeQuestion(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll(RegExp(r'[^a-z0-9\u0600-\u06FF ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static bool _hasAny(String text, List<String> terms) =>
      terms.any((term) => text.contains(normalizeQuestion(term)));

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _number(double number) => number == number.roundToDouble()
      ? number.toInt().toString()
      : number.toStringAsFixed(1);

  static String _dateTime(DateTime value) {
    final local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
  }

  static String _short(String value) =>
      value.length <= 160 ? value : '${value.substring(0, 157)}…';
}

class _DoseEntry {
  const _DoseEntry(this.medication, this.time, this.status);
  final CareMedication medication;
  final String time;
  final CareDoseStatus? status;
}
