import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../widgets/care_data_widgets.dart';

class CaregiverHomeScreen extends StatelessWidget {
  const CaregiverHomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context);
    final person = care.selectedPerson;
    final snapshot = care.snapshot;
    final medications = snapshot.medications.where((m) => !m.archived).toList();
    final activeAlerts = snapshot.alerts.where((a) => !a.resolved).length;
    final readings = snapshot.readings.toList()
      ..sort((a, b) => b.measuredAt.compareTo(a.measuredAt));
    return CareDataPage(
      title: trf('متابعة العائلة', 'Family care'),
      leadingContent: AppCard(
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const CircleAvatar(
            backgroundColor: AppColors.primarySoft,
            child: Icon(Icons.chat_bubble_outline, color: AppColors.primary),
          ),
          title: Text(trf('مساعد مقدم الرعاية', 'Caregiver assistant')),
          subtitle: Text(
            trf(
              'اسأل عن الأدوية والقياسات والتنبيهات لأي مسن مرتبط',
              'Ask about medications, readings, and alerts for any linked elder',
            ),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(Routes.caregiverAssistant),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (person != null)
            AppCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                title: Text(person.fullName),
                subtitle: Text(person.relationship),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(Routes.caregiverElderProfile),
              ),
            ),
          const SizedBox(height: 12),
          AppCard(
            child: Wrap(
              spacing: 24,
              runSpacing: 16,
              children: [
                _Count(
                  label: trf('الأدوية', 'Medications'),
                  value: medications.length,
                  onTap: () => context.push(Routes.caregiverElderProfile),
                ),
                _Count(
                  label: trf('تنبيهات نشطة', 'Active alerts'),
                  value: activeAlerts,
                  onTap: () => context.go(Routes.caregiverAlerts),
                ),
                _Count(
                  label: trf('قياسات مسجلة', 'Recorded readings'),
                  value: readings.length,
                  onTap: () => context.go(Routes.caregiverHealth),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            trf('آخر قياس مسجل', 'Latest recorded reading'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (readings.isEmpty)
            CareEmpty(
              message: trf(
                'لا توجد قياسات مسجلة بعد',
                'No recorded readings yet',
              ),
            )
          else
            AppCard(child: RecordedReadingTile(reading: readings.first)),
          const SizedBox(height: 16),
          AppCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.location_on_outlined),
              title: Text(trf('الموقع المشترك', 'Shared location')),
              subtitle: Text(
                snapshot.latestLocation == null
                    ? trf('لم تتم مشاركة موقع بعد', 'No shared location yet')
                    : '${snapshot.latestLocation!.latitude.toStringAsFixed(5)}, ${snapshot.latestLocation!.longitude.toStringAsFixed(5)}\n${careDate(snapshot.latestLocation!.capturedAt)}',
              ),
              onTap: () => context.go(Routes.caregiverSafeZone),
            ),
          ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.label, required this.value, required this.onTap});
  final String label;
  final int value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$value', style: Theme.of(context).textTheme.headlineMedium),
        Text(label),
      ],
    ),
  );
}
