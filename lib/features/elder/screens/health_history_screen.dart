import 'package:flutter/material.dart';

import '../../../core/care/care_models.dart';
import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../elder_data.dart';
import '../widgets/elder_widgets.dart';
import '../widgets/real_data_widgets.dart';

class HealthHistoryScreen extends StatelessWidget {
  const HealthHistoryScreen({super.key});
  Future<void> _edit(BuildContext context, [CareReading? reading]) async {
    final care = CareScope.of(context);
    final type =
        reading?.type ??
        await showDialog<CareReadingType>(
          context: context,
          builder: (ctx) => SimpleDialog(
            title: Text(trf('نوع القراءة', 'Reading type')),
            children: [
              for (final value in CareReadingType.values)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(ctx, value),
                  child: Text(readingName(value)),
                ),
            ],
          ),
        );
    if (type == null || !context.mounted) return;
    String? positive(String v) {
      final number = double.tryParse(v);
      if (number == null ||
          !number.isFinite ||
          number < 0 ||
          (type != CareReadingType.steps &&
              type != CareReadingType.sleep &&
              number == 0)) {
        return trf('أدخل قيمة رقمية صحيحة', 'Enter a valid number');
      }
      if (type == CareReadingType.steps && number != number.roundToDouble()) {
        return trf('الخطوات عدد صحيح', 'Steps must be a whole number');
      }
      return null;
    }

    final unit = reading?.unit ?? readingUnit(type);
    await showElderEditor(
      context,
      title: readingName(type),
      fields: [
        ElderField(
          'value',
          type == CareReadingType.bloodPressure
              ? trf('الضغط الانقباضي (mmHg)', 'Systolic (mmHg)')
              : '${readingName(type)} ($unit)',
          initial: reading?.value.toString() ?? '',
          required: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validate: positive,
        ),
        if (type == CareReadingType.bloodPressure)
          ElderField(
            'secondary',
            trf('الضغط الانبساطي (mmHg)', 'Diastolic (mmHg)'),
            initial: reading?.secondaryValue?.toString() ?? '',
            required: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validate: positive,
          ),
        ElderField(
          'date',
          trf('وقت القياس YYYY-MM-DD HH:mm', 'Measured at YYYY-MM-DD HH:mm'),
          initial: elderDateTime(reading?.measuredAt ?? DateTime.now()),
          required: true,
          validate: (v) {
            final d = DateTime.tryParse(v);
            return d == null ||
                    !RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}$').hasMatch(v) ||
                    elderDateTime(d) != v ||
                    d.isAfter(DateTime.now())
                ? trf(
                    'أدخل تاريخًا ووقتًا صحيحين غير مستقبليين',
                    'Enter a valid date and time, not in the future',
                  )
                : null;
          },
        ),
        ElderField(
          'notes',
          trf('ملاحظات اختيارية', 'Optional notes'),
          initial: reading?.notes ?? '',
          lines: 3,
        ),
      ],
      onSave: (v) async {
        final value = double.parse(v['value']!);
        final secondary = type == CareReadingType.bloodPressure
            ? double.parse(v['secondary']!)
            : null;
        if (secondary != null && secondary >= value) {
          throw ArgumentError(
            trf(
              'الضغط الانبساطي يجب أن يكون أقل من الانقباضي.',
              'Diastolic must be below systolic.',
            ),
          );
        }
        await care.saveReading(
          CareReading(
            id: reading?.id ?? '',
            type: type,
            value: value,
            secondaryValue: secondary,
            unit: unit,
            measuredAt: DateTime.parse(v['date']!),
            notes: v['notes']!,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context);
    final readings = [...care.snapshot.readings]
      ..sort((a, b) => b.measuredAt.compareTo(a.measuredAt));
    return ElderContentPage(
      title: trf('السجل الصحي', 'Health history'),
      loading: care.loading,
      error: care.error,
      onRefresh: care.refresh,
      children: [
        ElderActionButton(
          label: trf('إضافة قراءة يدوية', 'Add manual reading'),
          icon: Icons.add,
          onPressed: () => _edit(context),
        ),
        Text(
          trf(
            'القراءات مسجلة يدويًا. لا توجد ساعة أو أجهزة قياس متصلة، ولا يتم تشخيص النتائج داخل التطبيق.',
            'Readings are entered manually. No watch or measuring device is connected, and the app does not diagnose results.',
          ),
        ),
        if (readings.isEmpty)
          ElderEmpty(
            trf(
              'لا توجد قراءات صحية مسجلة بعد.',
              'No health readings have been recorded yet.',
            ),
          ),
        for (final reading in readings)
          ElderCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  readingName(reading.type),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  '${reading.value}${reading.secondaryValue == null ? '' : ' / ${reading.secondaryValue}'} ${reading.unit}',
                  textDirection: TextDirection.ltr,
                ),
                Text(elderDateTime(reading.measuredAt)),
                if (reading.notes.isNotEmpty) Text(reading.notes),
                Wrap(
                  children: [
                    TextButton(
                      onPressed: () => _edit(context, reading),
                      child: Text(trf('تعديل', 'Edit')),
                    ),
                    TextButton(
                      onPressed: () async {
                        if (await confirmElderAction(
                              context,
                              trf('حذف القراءة', 'Delete reading'),
                              readingName(reading.type),
                            ) &&
                            context.mounted) {
                          await runElderAction(
                            context,
                            () => care.deleteReading(reading.id),
                          );
                        }
                      },
                      child: Text(trf('حذف', 'Delete')),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
