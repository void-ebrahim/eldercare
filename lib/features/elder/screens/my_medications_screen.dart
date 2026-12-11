import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/care/care_models.dart';
import '../../../core/care/care_clock.dart';
import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/router/routes.dart';
import '../elder_data.dart';
import '../widgets/elder_widgets.dart';
import '../widgets/real_data_widgets.dart';

class MyMedicationsScreen extends StatefulWidget {
  const MyMedicationsScreen({super.key});
  @override
  State<MyMedicationsScreen> createState() => _MyMedicationsScreenState();
}

class _MyMedicationsScreenState extends State<MyMedicationsScreen> {
  bool _history = false;
  bool _saving = false;
  Future<void> _record(ElderDoseEntry entry, CareDoseStatus status) async {
    if (_saving) return;
    final care = CareScope.of(context);
    setState(() => _saving = true);
    await runElderAction(
      context,
      () => care.recordDose(entry.schedule.id, entry.day, status),
      success: trf('تم تسجيل الجرعة', 'Dose recorded'),
    );
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context);
    final entries = elderDosesForDay(care.snapshot, CareClock.today());
    final taken = entries
        .where((e) => e.log?.status == CareDoseStatus.taken)
        .length;
    final meds = care.snapshot.medications.where((m) => !m.archived).toList();
    final logs = [...care.snapshot.doses]
      ..sort((a, b) => b.day.compareTo(a.day));
    return ElderContentPage(
      title: trf('أدويتي', 'My medications'),
      bottomIndex: 2,
      loading: care.loading || _saving,
      error: care.error,
      onRefresh: care.refresh,
      children: [
        ElderCard(
          child: Text(
            trf(
              'جرعات اليوم: $taken من ${entries.length} تم تناولها',
              'Today: $taken of ${entries.length} doses taken',
            ),
            key: const Key('dose-summary'),
          ),
        ),
        ElderActionButton(
          label: trf('إضافة دواء', 'Add medication'),
          icon: Icons.add,
          onPressed: () => context.push(Routes.elderMedicationEdit),
        ),
        Row(
          children: [
            Expanded(
              child: ChoiceChip(
                label: Text(trf('اليوم', 'Today')),
                selected: !_history,
                onSelected: (_) => setState(() => _history = false),
              ),
            ),
            Expanded(
              child: ChoiceChip(
                label: Text(trf('السجل', 'History')),
                selected: _history,
                onSelected: (_) => setState(() => _history = true),
              ),
            ),
          ],
        ),
        if (_history) ...[
          if (logs.isEmpty)
            ElderEmpty(
              trf(
                'لم تُسجل أي جرعات حتى الآن.',
                'No doses have been recorded yet.',
              ),
            ),
          for (final log in logs)
            ElderCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  care.snapshot.medications
                          .where((m) => m.id == log.medicationId)
                          .map((m) => m.name)
                          .firstOrNull ??
                      trf('دواء مؤرشف', 'Archived medication'),
                ),
                subtitle: Text(
                  '${elderDateTime(log.day).split(' ').first} • ${doseStatus(log.status)}',
                ),
                leading: Icon(
                  log.status == CareDoseStatus.taken
                      ? Icons.check_circle
                      : Icons.cancel_outlined,
                ),
              ),
            ),
        ] else ...[
          if (entries.isEmpty)
            ElderEmpty(
              trf(
                'لا توجد جرعات مجدولة لليوم.',
                'No doses are scheduled for today.',
              ),
            ),
          for (final entry in entries)
            ElderCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.medication.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text('${entry.medication.dosage} • ${entry.schedule.time}'),
                  if (entry.medication.instructions.isNotEmpty)
                    Text(entry.medication.instructions),
                  Text(doseStatus(entry.log?.status)),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed:
                            _saving || entry.log?.status == CareDoseStatus.taken
                            ? null
                            : () => _record(entry, CareDoseStatus.taken),
                        icon: const Icon(Icons.check),
                        label: Text(trf('تناولتها', 'Taken')),
                      ),
                      TextButton(
                        onPressed:
                            _saving ||
                                entry.log?.status == CareDoseStatus.missed
                            ? null
                            : () => _record(entry, CareDoseStatus.missed),
                        child: Text(trf('لم أتناولها', 'Not taken')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          if (meds.isNotEmpty)
            Text(
              trf('إدارة الأدوية', 'Manage medications'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          for (final med in meds)
            ElderCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(med.name),
                subtitle: Text(med.dosage),
                onTap: () =>
                    context.push(Routes.elderMedicationEdit, extra: med),
                trailing: IconButton(
                  tooltip: trf('أرشفة الدواء', 'Archive medication'),
                  icon: const Icon(Icons.archive_outlined),
                  onPressed: _saving
                      ? null
                      : () async {
                          if (await confirmElderAction(
                                context,
                                trf('أرشفة الدواء', 'Archive medication'),
                                trf(
                                  'يتوقف ظهوره في جرعات اليوم ويظل سجله محفوظًا.',
                                  'Remove it from daily doses and keep its recorded history.',
                                ),
                              ) &&
                              context.mounted) {
                            setState(() => _saving = true);
                            await runElderAction(
                              context,
                              () => care.archiveMedication(med.id),
                            );
                            if (mounted) setState(() => _saving = false);
                          }
                        },
                ),
              ),
            ),
        ],
      ],
    );
  }
}
