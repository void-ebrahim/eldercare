import 'package:flutter/material.dart';

import '../../../core/care/care_models.dart';
import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/widgets/app_card.dart';
import '../widgets/care_data_widgets.dart';

class CaregiverElderProfileScreen extends StatelessWidget {
  const CaregiverElderProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context);
    final snapshot = care.snapshot;
    final meds = snapshot.medications.where((m) => !m.archived).toList();
    final card = snapshot.medicalCard;
    return Scaffold(
      appBar: AppBar(title: Text(trf('ملف كبير السن', 'Elder profile'))),
      body: CareDataPage(
        title: trf('الملف والأدوية', 'Profile and medications'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (care.selectedPerson != null)
              AppCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    child: Icon(Icons.person_outline),
                  ),
                  title: Text(care.selectedPerson!.fullName),
                  subtitle: Text(
                    [
                      care.selectedPerson!.relationship,
                      care.selectedPerson!.phone,
                    ].where((v) => v.isNotEmpty).join(' · '),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Text(
              trf('البطاقة الطبية', 'Medical card'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (card == null)
              CareEmpty(
                message: trf(
                  'لم تُسجل بطاقة طبية بعد',
                  'No medical card recorded yet',
                ),
              )
            else
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Field(trf('فصيلة الدم', 'Blood type'), card.bloodType),
                    _Field(
                      trf('الحالات الصحية', 'Conditions'),
                      card.conditions,
                    ),
                    _Field(trf('الحساسية', 'Allergies'), card.allergies),
                    _Field(trf('ملاحظات', 'Notes'), card.notes),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            Text(
              trf('الأدوية المسجلة', 'Recorded medications'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (meds.isEmpty)
              CareEmpty(
                message: trf(
                  'لا توجد أدوية مسجلة بعد',
                  'No recorded medications yet',
                ),
              ),
            for (final med in meds)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      med.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(med.dosage),
                    if (med.instructions.isNotEmpty) Text(med.instructions),
                    const SizedBox(height: 8),
                    for (final schedule in med.schedules)
                      Text(
                        '${schedule.time} · ${_weekdays(schedule.weekdays)}',
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            Text(
              trf('سجل تناول الجرعات', 'Dose history'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (snapshot.doses.isEmpty)
              CareEmpty(
                message: trf('لم تُسجل جرعات بعد', 'No doses recorded yet'),
              )
            else
              AppCard(
                child: Column(
                  children: [
                    for (final dose in snapshot.doses)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          _medicationName(
                            snapshot.medications,
                            dose.medicationId,
                          ),
                        ),
                        subtitle: Text(
                          '${dose.day.year}-${dose.day.month.toString().padLeft(2, '0')}-${dose.day.day.toString().padLeft(2, '0')}',
                        ),
                        trailing: Text(
                          dose.status == CareDoseStatus.taken
                              ? trf('تم تناولها', 'Taken')
                              : trf('فائتة', 'Missed'),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            Text(
              trf('جهات الاتصال المسجلة', 'Recorded contacts'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (snapshot.contacts.isEmpty)
              CareEmpty(
                message: trf(
                  'لا توجد جهات اتصال مسجلة',
                  'No recorded contacts',
                ),
              )
            else
              AppCard(
                child: Column(
                  children: [
                    for (final contact in snapshot.contacts)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(contact.name),
                        subtitle: Text(
                          '${contact.relationship}\n${contact.phone}',
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Text(
      '$label: ${value.isEmpty ? trf('غير مسجل', 'Not recorded') : value}',
    ),
  );
}

String _medicationName(List<CareMedication> meds, String id) {
  for (final med in meds) {
    if (med.id == id) return med.name;
  }
  return trf('دواء مؤرشف', 'Archived medication');
}

String _weekdays(List<int> days) {
  final names = AppLocale.isEn
      ? ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
      : [
          'الإثنين',
          'الثلاثاء',
          'الأربعاء',
          'الخميس',
          'الجمعة',
          'السبت',
          'الأحد',
        ];
  return days
      .where((d) => d >= 1 && d <= 7)
      .map((d) => names[d - 1])
      .join('، ');
}
