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

class MedicationReminderScreen extends StatefulWidget {
  const MedicationReminderScreen({super.key});
  @override
  State<MedicationReminderScreen> createState() =>
      _MedicationReminderScreenState();
}

class _MedicationReminderScreenState extends State<MedicationReminderScreen> {
  bool _saving = false;
  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context);
    final pending = elderDosesForDay(
      care.snapshot,
      CareClock.today(),
    ).where((e) => e.log == null).toList();
    final entry = pending.firstOrNull;
    return ElderContentPage(
      title: trf('جرعات اليوم', 'Today’s doses'),
      loading: care.loading || _saving,
      error: care.error,
      onRefresh: care.refresh,
      children: [
        if (entry == null)
          ElderEmpty(
            trf(
              'لا توجد جرعات غير مسجلة لليوم.',
              'No unrecorded doses for today.',
            ),
          )
        else
          ElderCard(
            child: Column(
              children: [
                const Icon(Icons.medication_outlined, size: 64),
                Text(
                  entry.medication.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(entry.medication.dosage),
                Text(entry.schedule.time),
                if (entry.medication.instructions.isNotEmpty)
                  Text(entry.medication.instructions),
                const SizedBox(height: 20),
                ElderActionButton(
                  label: trf('تناولت هذه الجرعة', 'I took this dose'),
                  onPressed: _saving
                      ? null
                      : () async {
                          setState(() => _saving = true);
                          await runElderAction(
                            context,
                            () => care.recordDose(
                              entry.schedule.id,
                              entry.day,
                              CareDoseStatus.taken,
                            ),
                            success: trf('تم تسجيل الجرعة', 'Dose recorded'),
                          );
                          if (mounted) setState(() => _saving = false);
                        },
                ),
              ],
            ),
          ),
        ElderActionButton(
          label: trf('عرض كل الأدوية', 'View all medications'),
          outlined: true,
          onPressed: () => context.go(Routes.elderMedications),
        ),
      ],
    );
  }
}
