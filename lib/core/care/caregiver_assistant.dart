import 'care_models.dart';
import 'care_schedule.dart';

enum CareAssistantTopic {
  summary,
  medications,
  unrecordedDoses,
  readings,
  alerts,
  location,
  help,
}

class CareAssistantReply {
  const CareAssistantReply({required this.text, required this.topic});

  final String text;
  final CareAssistantTopic topic;
}

/// A local, rule-based reader of an already authorized elder snapshot.
///
/// It neither fetches data nor establishes access. Callers must supply the
/// selected elder's current snapshot after checking the active caregiver link.
/// Location has no elder ID, so its ownership depends on that snapshot scope.
class CaregiverAssistant {
  const CaregiverAssistant();

  CareAssistantReply answer({
    required String question,
    required CarePerson elder,
    required CareSnapshot snapshot,
    required DateTime today,
    required bool english,
    CareAssistantTopic? topic,
  }) {
    String say(String ar, String en) => english ? en : ar;
    CareAssistantReply reply(CareAssistantTopic kind, String text) =>
        CareAssistantReply(text: text, topic: kind);

    if (elder.id.trim().isEmpty) {
      return reply(
        CareAssistantTopic.help,
        say(
          'اختَر شخصًا مرتبطًا بحسابك أولًا.',
          'Choose an elder actively linked to your account first.',
        ),
      );
    }

    final normalized = _normalize(question);
    if (_unsupportedPeriod(normalized, question)) {
      return reply(
        CareAssistantTopic.help,
        say(
          'أعرض جدول أدوية اليوم وآخر القياسات والموقع والتنبيهات غير المغلقة فقط. '
              'لا أستطيع استخراج تقرير للفترة المطلوبة هنا.',
          'I can show today’s medication schedule, the latest readings and saved '
              'location, and unresolved alerts. Reports for the requested period '
              'are not supported here.',
        ),
      );
    }
    if (_medicalAdvice(normalized)) {
      return reply(
        CareAssistantTopic.help,
        say(
          'أنا مساعد سجلات محلي يعمل بقواعد محددة. أقدر أعرض البيانات المسجلة '
              'للشخص المختار، لكن لا أشخّص حالة أو أحكم أن القياس طبيعي أو أحدد '
              'علاجًا أو أغيّر جرعة. اسأل الطبيب أو الصيدلي عن القرارات الطبية.',
          'I am a local, rule-based records assistant. I can show the selected '
              'elder’s recorded data, but cannot diagnose, judge whether a '
              'reading is normal, prescribe treatment, or change a dose. Ask a '
              'doctor or pharmacist about medical decisions.',
        ),
      );
    }
    if (_actionRequest(normalized)) {
      return reply(
        CareAssistantTopic.help,
        say(
          'لم أنفّذ أي تغيير. المساعد يقرأ السجلات فقط. إضافة الأدوية والقياسات '
              'وتعديلها تتم من أقسام التطبيق بحساب كبير السن؛ مقدم الرعاية '
              'يعرض بيانات الأشخاص المرتبطين به. لإرسال استغاثة استخدم زر '
              'الاستغاثة في التطبيق، وليس المحادثة.',
          'No change was made. This assistant only reads records. Medications '
              'and readings are added or edited in the app using the elder’s '
              'account; caregivers view their linked elders’ records. Use the '
              'app’s SOS control to send an SOS, not this conversation.',
        ),
      );
    }

    final selectedTopic = topic ?? _topic(normalized);
    if (selectedTopic == null) {
      return reply(
        CareAssistantTopic.help,
        say(
          'لم أفهم طلبًا محددًا عن السجلات. جرّب: ملخص اليوم، أدوية اليوم، '
              'الجرعات غير المسجلة، آخر القياسات، التنبيهات، أو آخر موقع. '
              'أنا مساعد محلي بقواعد محددة، وأعرض بيانات الشخص المختار فقط.',
          'I could not identify a supported records question. Try: today’s '
              'summary, today’s medications, unrecorded doses, latest readings, '
              'alerts, or last saved location. I am a local, rule-based '
              'assistant and only show the selected elder’s records.',
        ),
      );
    }

    // Scope every identifiable record before any aggregation or formatting.
    final data = CareSnapshot(
      medications: snapshot.medications
          .where((m) => m.elderId == elder.id)
          .toList(),
      doses: snapshot.doses,
      readings: snapshot.readings.where((r) => r.elderId == elder.id).toList(),
      alerts: snapshot.alerts.where((a) => a.elderId == elder.id).toList(),
      latestLocation: snapshot.latestLocation,
    );
    final doses = elderDosesForDay(data, today);
    final readings = _latestReadings(data.readings);
    final alerts = data.alerts.where((a) => !a.resolved).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final person = elder.fullName.trim().isEmpty
        ? say('الشخص المختار', 'Selected elder')
        : elder.fullName;
    final day = _date(today);

    switch (selectedTopic) {
      case CareAssistantTopic.summary:
        final taken = doses
            .where((d) => d.log?.status == CareDoseStatus.taken)
            .length;
        final notTaken = doses
            .where((d) => d.log?.status == CareDoseStatus.missed)
            .length;
        final unrecorded = doses.where((d) => d.log == null).length;
        final location = data.latestLocation;
        return reply(
          selectedTopic,
          [
            say(
              'ملخص سجلات $person — $day',
              'Records summary for $person — $day',
            ),
            doses.isEmpty
                ? say(
                    '• لا توجد جرعات مجدولة مسجلة لهذا اليوم.',
                    '• No recorded doses are scheduled for this day.',
                  )
                : say(
                    '• جرعات اليوم: ${doses.length}؛ مسجلة كمتناولة: $taken؛ '
                        'مسجلة كغير متناولة: $notTaken؛ غير مسجلة: $unrecorded.',
                    '• Today’s doses: ${doses.length}; recorded as taken: $taken; '
                        'recorded as not taken: $notTaken; unrecorded: $unrecorded.',
                  ),
            readings.isEmpty
                ? say('• لا توجد قياسات مسجلة.', '• No readings are recorded.')
                : say(
                    '• آخر قياس محفوظ لكل نوع:',
                    '• Latest saved reading of each type:',
                  ),
            ...readings.map((r) => '  ${_reading(r, english)}'),
            say(
              '• تنبيهات مسجلة غير مغلقة: ${alerts.length}.',
              '• Recorded unresolved alerts: ${alerts.length}.',
            ),
            if (alerts.isNotEmpty)
              say(
                '  أحدثها: ${_alertName(alerts.first.kind, english)} — '
                    '${_timestamp(alerts.first.createdAt)}.',
                '  Latest: ${_alertName(alerts.first.kind, english)} — '
                    '${_timestamp(alerts.first.createdAt)}.',
              ),
            location == null
                ? say('• لا يوجد موقع محفوظ.', '• No saved location.')
                : say(
                    '• آخر موقع محفوظ: ${_timestamp(location.capturedAt)}؛ ليس بثًا مباشرًا.',
                    '• Last saved location: ${_timestamp(location.capturedAt)}; not live tracking.',
                  ),
            say(
              'عدم تسجيل جرعة لا يعني أنها فاتت، وغياب البيانات لا يثبت سلامة الحالة.',
              'An unrecorded dose does not establish a missed dose; missing data does not establish health or safety.',
            ),
          ].join('\n'),
        );

      case CareAssistantTopic.medications:
      case CareAssistantTopic.unrecordedDoses:
        final unrecordedOnly =
            selectedTopic == CareAssistantTopic.unrecordedDoses;
        final notTakenOnly = !unrecordedOnly && _notTaken(normalized);
        final takenOnly =
            !unrecordedOnly && !notTakenOnly && _taken(normalized);
        final shown = doses
            .where(
              (d) => unrecordedOnly
                  ? d.log == null
                  : notTakenOnly
                  ? d.log?.status == CareDoseStatus.missed
                  : takenOnly
                  ? d.log?.status == CareDoseStatus.taken
                  : true,
            )
            .toList();
        final heading = unrecordedOnly
            ? say('الجرعات غير المسجلة', 'Unrecorded doses')
            : notTakenOnly
            ? say('الجرعات المسجلة كغير متناولة', 'Doses recorded as not taken')
            : takenOnly
            ? say('الجرعات المسجلة كمتناولة', 'Doses recorded as taken')
            : say('جدول أدوية اليوم', 'Today’s medication schedule');
        return reply(
          selectedTopic,
          [
            '$heading — $person — $day',
            if (doses.isEmpty)
              say(
                'لا توجد جرعات مجدولة مسجلة لهذا اليوم.',
                'No recorded doses are scheduled for this day.',
              )
            else if (shown.isEmpty)
              say(
                'لا توجد جرعات في جدول اليوم بالحالة المطلوبة.',
                'No doses in today’s schedule have the requested recorded status.',
              ),
            ...shown.map((d) {
              final med = d.medication;
              final dosage = med.dosage.trim().isEmpty
                  ? say('الجرعة غير مسجلة', 'Dosage not recorded')
                  : med.dosage;
              final name = med.name.trim().isEmpty
                  ? say('دواء بدون اسم مسجل', 'Medication name not recorded')
                  : med.name;
              return '• ${d.schedule.time} — $name — $dosage — '
                  '${_doseStatus(d.log?.status, english)}'
                  '${med.instructions.trim().isEmpty ? '' : '\n  ${say('التعليمات المسجلة', 'Recorded instructions')}: ${med.instructions}'}';
            }),
            say(
              'الأوقات مواعيد مجدولة؛ وقت التناول الفعلي غير متاح في سجل الجرعة. '
                  '«غير مسجلة» لا تعني فائتة أو متأخرة.',
              'Times are scheduled times; actual ingestion times are not stored '
                  'in dose records. “Unrecorded” does not mean missed or overdue.',
            ),
          ].join('\n'),
        );

      case CareAssistantTopic.readings:
        final requestedTypes = _readingTypes(normalized);
        final types = requestedTypes.isEmpty
            ? CareReadingType.values
            : requestedTypes;
        return reply(
          selectedTopic,
          [
            say(
              'آخر القياسات المسجلة — $person',
              'Latest recorded readings — $person',
            ),
            ...types.map((type) {
              final matches = readings.where((r) => r.type == type);
              return matches.isEmpty
                  ? say(
                      '• ${_readingName(type, english)}: لا يوجد قياس مسجل.',
                      '• ${_readingName(type, english)}: no reading recorded.',
                    )
                  : '• ${_reading(matches.first, english)}';
            }),
            say(
              'قد تكون القياسات قديمة؛ لا أقيّمها طبيًا.',
              'Readings may be old; I do not interpret them medically.',
            ),
          ].join('\n'),
        );

      case CareAssistantTopic.alerts:
        return reply(
          selectedTopic,
          [
            say(
              'التنبيهات المسجلة غير المغلقة — $person',
              'Recorded unresolved alerts — $person',
            ),
            if (alerts.isEmpty)
              say(
                'لا توجد تنبيهات غير مغلقة في السجلات المتاحة؛ هذا لا يثبت سلامة الحالة.',
                'No unresolved alerts appear in the available records; this does not establish health or safety.',
              ),
            ...alerts.map(
              (a) =>
                  '• ${_alertName(a.kind, english)} — '
                  '${_timestamp(a.createdAt)}'
                  '${a.message.trim().isEmpty ? '' : '\n  ${a.message}'}',
            ),
            if (alerts.isNotEmpty)
              say(
                'هذه حالة السجل، وليست إثباتًا لوصول إشعار إلى مقدم الرعاية.',
                'These are saved alert records, not confirmation that a notification was delivered.',
              ),
          ].join('\n'),
        );

      case CareAssistantTopic.location:
        final location = data.latestLocation;
        return reply(
          selectedTopic,
          [
            say('آخر موقع محفوظ — $person', 'Last saved location — $person'),
            if (location == null)
              say(
                'لا يوجد موقع محفوظ لهذا الشخص في البيانات المتاحة.',
                'No location for this elder is saved in the available data.',
              )
            else ...[
              say(
                '• خط العرض: ${location.latitude}؛ خط الطول: ${location.longitude}.',
                '• Latitude: ${location.latitude}; longitude: ${location.longitude}.',
              ),
              say(
                '• وقت التسجيل: ${_timestamp(location.capturedAt)}.',
                '• Recorded at: ${_timestamp(location.capturedAt)}.',
              ),
              location.accuracy == null
                  ? say(
                      '• دقة الموقع غير مسجلة.',
                      '• Location accuracy is not recorded.',
                    )
                  : say(
                      '• الدقة المسجلة: ${_number(location.accuracy!)} متر.',
                      '• Recorded accuracy: ${_number(location.accuracy!)} m.',
                    ),
              say(
                'هذا آخر موقع محفوظ وقد يكون قديمًا؛ ليس تتبعًا مباشرًا أو إثباتًا لمكانه الآن.',
                'This saved location may be old; it is not live tracking or confirmation of the elder’s current position.',
              ),
            ],
          ].join('\n'),
        );

      case CareAssistantTopic.help:
        return reply(
          selectedTopic,
          say(
            'أنا مساعد سجلات محلي يعمل بقواعد محددة، وليس نموذج ذكاء اصطناعي. '
                'أعرض سجلات $person فقط: ملخص اليوم، جدول الأدوية وحالات جرعات '
                'اليوم، الجرعات غير المسجلة، آخر قياس لكل نوع، التنبيهات غير '
                'المغلقة، وآخر موقع محفوظ. لا أعدّل بيانات أو أرسل تنبيهات أو '
                'أقدّم تشخيصًا أو قرارات علاجية. اختَر كبير السن من صفحة الرعاية '
                'لعرض سجلاته. إضافة الأدوية والقياسات وتعديلها تتم بحساب كبير السن.',
            'I am a local, rule-based records assistant, not an AI model. I only '
                'read $person’s records: today’s summary, medication schedule and '
                'dose statuses, unrecorded doses, the latest reading of each type, '
                'unresolved alerts, and the last saved location. I do not change '
                'records, send alerts, diagnose, or make treatment decisions. '
                'Select an elder on the care screen to read their records. '
                'Medications and readings are added or edited using the elder’s account.',
          ),
        );
    }
  }
}

String _normalize(String text) {
  const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
  const persianDigits = '۰۱۲۳۴۵۶۷۸۹';
  var result = text.toLowerCase();
  for (var i = 0; i < 10; i++) {
    result = result
        .replaceAll(arabicDigits[i], '$i')
        .replaceAll(persianDigits[i], '$i');
  }
  return result
      .replaceAll(RegExp('[\u0610-\u061a\u064b-\u065f\u0670\u06d6-\u06ed]'), '')
      .replaceAll('ـ', '')
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll(RegExp('[^a-z0-9\u0621-\u063a\u0641-\u064a\\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

bool _has(String question, List<String> phrases) =>
    phrases.any((p) => ' $question '.contains(' ${_normalize(p)} '));

bool _unsupportedPeriod(String q, String raw) =>
    _has(q, [
      'أمس',
      'امبارح',
      'بكرة',
      'بكرا',
      'غدا',
      'الأسبوع',
      'الاسبوعين',
      'الشهر',
      'السنة',
      'الفترة',
      'سابق',
      'السابقة',
      'منذ',
      'بين',
      'تاريخ',
      'يومين',
      'اليومين',
      'الأيام',
      'الفاتت',
      'الماضية',
      'الماضي',
      'قبل يوم',
      'قبل اسبوع',
      'قبل شهر',
      'الصبح',
      'بالليل',
      'بليل',
      'yesterday',
      'tomorrow',
      'week',
      'weeks',
      'month',
      'months',
      'year',
      'years',
      'history',
      'historical',
      'previous',
      'before',
      'after',
      'since',
      'between',
      'days',
      'morning',
      'afternoon',
      'evening',
      'tonight',
    ]) ||
    RegExp(r'\b\d{4}[-/]\d{1,2}[-/]\d{1,2}\b').hasMatch(raw) ||
    RegExp(r'\b(last|past|next) \d+ (day|days|hour|hours)\b').hasMatch(q) ||
    RegExp(r'(^| )\d+ (ايام|يوم|ساعات|ساعه)( |$)').hasMatch(q);

bool _medicalAdvice(String q) => _has(q, [
  'طبيعي',
  'طبيعية',
  'طبيعيه',
  'عالي',
  'عالية',
  'مرتفع',
  'منخفض',
  'واطي',
  'خطر',
  'آمن',
  'كويس',
  'كويسة',
  'سليم',
  'علاج',
  'تشخيص',
  'أعراض',
  'اعراضه',
  'دوخة',
  'دوخه',
  'ألم',
  'نزود',
  'ازود',
  'أزود',
  'أقلل',
  'اقلل',
  'أوقف',
  'اوقف',
  'بديل',
  'بدائل',
  'تنصح',
  'أنصح',
  'نصيحة',
  'نصيحه',
  'اعمل اي',
  'أعمل إيه',
  'نعمل ايه',
  'ياخد ايه',
  'ياخد كام',
  'اخد كام',
  'جرعة مناسبة',
  'جرعة زيادة',
  'هل ياخد',
  'هل اخد',
  'normal',
  'safe',
  'unsafe',
  'dangerous',
  'high',
  'low',
  'diagnose',
  'diagnosis',
  'treatment',
  'symptom',
  'symptoms',
  'prescribe',
  'recommend',
  'should',
  'increase',
  'decrease',
  'stop',
  'change dose',
  'extra dose',
  'double dose',
  'what to do',
  'can i take',
  'can he take',
  'can she take',
]);

bool _actionRequest(String q) => _has(q, [
  'ضيف',
  'اضيف',
  'أضف',
  'سجل',
  'سجلي',
  'احذف',
  'امسح',
  'عدل',
  'عدلي',
  'ابعت',
  'ارسل',
  'اربط',
  'add',
  'delete',
  'update',
  'edit',
  'remove',
  'send',
  'set',
  'connect',
  'pair',
  'record a',
]);

CareAssistantTopic? _topic(String q) {
  if (_has(q, [
    'مساعدة',
    'مساعده',
    'تقدر تعمل ايه',
    'بتعمل ايه',
    'help',
    'what can you do',
  ])) {
    return CareAssistantTopic.help;
  }
  if (_has(q, [
    'غير مسجلة',
    'غير مسجل',
    'لم تسجل',
    'مش متسجلة',
    'لسه متسجلتش',
    'باقي الجرعات',
    'الجرعات الباقية',
    'unrecorded',
    'not recorded',
    'pending doses',
  ])) {
    return CareAssistantTopic.unrecordedDoses;
  }
  if (_has(q, [
    'تنبيه',
    'تنبيهات',
    'التنبيهات',
    'انذار',
    'انذارات',
    'استغاثة',
    'استغاثه',
    'سقوط',
    'الطوارئ',
    'alert',
    'alerts',
    'sos',
    'fall',
  ])) {
    return CareAssistantTopic.alerts;
  }
  if (_has(q, [
    'موقع',
    'الموقع',
    'مكانه',
    'فين',
    'location',
    'where',
    'position',
  ])) {
    return CareAssistantTopic.location;
  }
  if (_readingTypes(q).isNotEmpty ||
      _has(q, [
        'قياسات',
        'القياسات',
        'قراءات',
        'القراءات',
        'قياس',
        'readings',
        'reading',
        'vitals',
        'measurements',
      ])) {
    return CareAssistantTopic.readings;
  }
  if (_has(q, [
    'دواء',
    'الدواء',
    'أدوية',
    'الأدوية',
    'ادويته',
    'دوا',
    'الدوا',
    'الدواية',
    'ادويه',
    'جرعات',
    'الجرعات',
    'جرعة',
    'الجرعة',
    'علاجه',
    'medication',
    'medications',
    'medicine',
    'medicines',
    'dose',
    'doses',
  ])) {
    return CareAssistantTopic.medications;
  }
  if (_has(q, ['ملخص', 'الملخص', 'حالته', 'summary', 'overview'])) {
    return CareAssistantTopic.summary;
  }
  return null;
}

bool _notTaken(String q) => _has(q, [
  'لم يتم تناولها',
  'غير متناولة',
  'لم يتناولها',
  'متاخدتش',
  'ماخدهاش',
  'missed',
  'not taken',
  'did not take',
  'has not taken',
]);

bool _taken(String q) => _has(q, [
  'المتناولة',
  'المتناوله',
  'تم تناولها',
  'اتاخدت',
  'اخدها',
  'taken',
  'took',
]);

List<CareReadingType> _readingTypes(String q) => [
  if (_has(q, [
    'ضغط',
    'الضغط',
    'والضغط',
    'وضغط',
    'ضغط الدم',
    'blood pressure',
    'bp',
  ]))
    CareReadingType.bloodPressure,
  if (_has(q, [
    'نبض',
    'النبض',
    'والنبض',
    'ونبض',
    'القلب',
    'heart rate',
    'pulse',
  ]))
    CareReadingType.heartRate,
  if (_has(q, ['سكر', 'السكر', 'والسكر', 'وسكر', 'blood sugar', 'glucose']))
    CareReadingType.bloodSugar,
  if (_has(q, ['وزن', 'الوزن', 'والوزن', 'ووزن', 'weight']))
    CareReadingType.weight,
  if (_has(q, ['خطوات', 'الخطوات', 'والخطوات', 'وخطوات', 'steps']))
    CareReadingType.steps,
  if (_has(q, ['نوم', 'النوم', 'والنوم', 'ونوم', 'sleep']))
    CareReadingType.sleep,
];

List<CareReading> _latestReadings(List<CareReading> readings) {
  final latest = <CareReadingType, CareReading>{};
  for (final reading in readings) {
    final previous = latest[reading.type];
    if (previous == null || reading.measuredAt.isAfter(previous.measuredAt)) {
      latest[reading.type] = reading;
    }
  }
  return [
    for (final type in CareReadingType.values)
      if (latest[type] != null) latest[type]!,
  ];
}

String _reading(CareReading reading, bool english) {
  final secondary = reading.secondaryValue;
  final value = reading.type == CareReadingType.bloodPressure
      ? '${_number(reading.value)}/${secondary == null ? (english ? 'not recorded' : 'غير مسجل') : _number(secondary)}'
      : _number(reading.value);
  final unit = reading.unit.trim().isEmpty
      ? (english ? '(unit not recorded)' : '(الوحدة غير مسجلة)')
      : reading.unit;
  return '${_readingName(reading.type, english)}: $value $unit — ${_timestamp(reading.measuredAt)}';
}

String _readingName(CareReadingType type, bool english) => switch (type) {
  CareReadingType.bloodPressure => english ? 'Blood pressure' : 'ضغط الدم',
  CareReadingType.heartRate => english ? 'Heart rate' : 'نبض القلب',
  CareReadingType.bloodSugar => english ? 'Blood sugar' : 'سكر الدم',
  CareReadingType.weight => english ? 'Weight' : 'الوزن',
  CareReadingType.steps => english ? 'Steps' : 'الخطوات',
  CareReadingType.sleep => english ? 'Sleep' : 'النوم',
};

String _doseStatus(CareDoseStatus? status, bool english) => switch (status) {
  CareDoseStatus.taken => english ? 'Recorded as taken' : 'مسجلة كمتناولة',
  CareDoseStatus.missed =>
    english ? 'Recorded as not taken' : 'مسجلة كغير متناولة',
  null => english ? 'Not recorded' : 'غير مسجلة',
};

String _alertName(CareAlertKind kind, bool english) => switch (kind) {
  CareAlertKind.sos => english ? 'SOS request' : 'طلب استغاثة',
  CareAlertKind.fall => english ? 'Fall alert' : 'تنبيه سقوط',
  CareAlertKind.safeZoneExit =>
    english ? 'Safe-zone exit alert' : 'تنبيه مغادرة النطاق الآمن',
  CareAlertKind.medicationMissed =>
    english ? 'Medication not-taken alert' : 'تنبيه جرعة غير متناولة',
};

String _number(double value) => value.isFinite
    ? (value == value.truncateToDouble()
          ? value.toInt().toString()
          : value.toString())
    : '—';

String _two(int value) => value.toString().padLeft(2, '0');
String _date(DateTime value) =>
    '${value.year}-${_two(value.month)}-${_two(value.day)}';

String _timestamp(DateTime value) {
  final local = value.toLocal();
  final offset = local.timeZoneOffset;
  final minutes = offset.inMinutes.abs();
  final sign = offset.isNegative ? '-' : '+';
  return '${_date(local)} ${_two(local.hour)}:${_two(local.minute)} '
      'UTC$sign${_two(minutes ~/ 60)}:${_two(minutes % 60)}';
}
