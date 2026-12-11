import 'package:flutter/material.dart';

import '../../../core/care/care_models.dart';
import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/widgets/user_avatar.dart';
import '../widgets/elder_widgets.dart';
import '../widgets/real_data_widgets.dart';

class MedicalCardScreen extends StatelessWidget {
  const MedicalCardScreen({super.key});
  Future<void> _edit(BuildContext context) async {
    final care = CareScope.of(context),
        card = CareScope.of(context).snapshot.medicalCard;
    await showElderEditor(
      context,
      title: trf('تعديل البطاقة الطبية', 'Edit medical card'),
      fields: [
        ElderField(
          'blood',
          trf('فصيلة الدم (اختياري)', 'Blood type (optional)'),
          initial: card?.bloodType ?? '',
        ),
        ElderField(
          'conditions',
          trf('الأمراض والحالات المسجلة', 'Medical conditions'),
          initial: card?.conditions ?? '',
          lines: 3,
        ),
        ElderField(
          'allergies',
          trf('الحساسية المسجلة', 'Allergies'),
          initial: card?.allergies ?? '',
          lines: 3,
        ),
        ElderField(
          'notes',
          trf('ملاحظات طبية', 'Medical notes'),
          initial: card?.notes ?? '',
          lines: 3,
        ),
      ],
      onSave: (v) => care.saveMedicalCard(
        CareMedicalCard(
          bloodType: v['blood']!,
          conditions: v['conditions']!,
          allergies: v['allergies']!,
          notes: v['notes']!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context),
        card = CareScope.of(context).snapshot.medicalCard;
    String value(String? text) => text == null || text.trim().isEmpty
        ? trf('لم يُسجل', 'Not recorded')
        : text;
    return ElderContentPage(
      title: trf('البطاقة الطبية', 'Medical card'),
      loading: care.loading,
      error: care.error,
      onRefresh: care.refresh,
      children: [
        ElderCard(
          child: Column(
            children: [
              const UserAvatar(size: 64),
              Text(
                care.profile?.fullName ?? '',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(care.profile?.email ?? ''),
            ],
          ),
        ),
        for (final item in [
          (trf('فصيلة الدم', 'Blood type'), card?.bloodType),
          (trf('الحالات الطبية', 'Medical conditions'), card?.conditions),
          (trf('الحساسية', 'Allergies'), card?.allergies),
          (trf('ملاحظات', 'Notes'), card?.notes),
        ])
          ElderCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.$1, style: Theme.of(context).textTheme.titleMedium),
                Text(value(item.$2)),
              ],
            ),
          ),
        Text(
          trf(
            'هذه معلومات يدخلها صاحب الحساب ولا تمثل تشخيصًا أو سجلًا طبيًا معتمدًا.',
            'These details are entered by the account owner and are not a verified medical record.',
          ),
        ),
        ElderActionButton(
          label: trf('تعديل البطاقة', 'Edit card'),
          icon: Icons.edit_outlined,
          onPressed: () => _edit(context),
        ),
      ],
    );
  }
}
