import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/platform/device_actions.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/user_avatar.dart';
import '../widgets/elder_widgets.dart';
import '../widgets/real_data_widgets.dart';

class FamilyMonitoringScreen extends StatefulWidget {
  const FamilyMonitoringScreen({super.key});
  @override
  State<FamilyMonitoringScreen> createState() => _FamilyMonitoringScreenState();
}

class _FamilyMonitoringScreenState extends State<FamilyMonitoringScreen> {
  bool _saving = false;
  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context);
    return ElderContentPage(
      title: trf('مقدمو الرعاية المرتبطون', 'Linked caregivers'),
      loading: care.loading || _saving,
      error: care.error,
      onRefresh: care.refresh,
      children: [
        if (care.snapshot.peers.isEmpty)
          ElderEmpty(
            trf(
              'لا يوجد مقدم رعاية مرتبط بحسابك. شارك رمز ربط جديدًا مع شخص تثق به.',
              'No caregiver is linked. Share a new link code with someone you trust.',
            ),
          ),
        for (final person in care.snapshot.peers)
          ElderCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const UserAvatar(size: 48),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        person.fullName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                if (person.relationship.isNotEmpty) Text(person.relationship),
                if (person.phone.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => runElderAction(
                      context,
                      () => DeviceActions.dial(person.phone),
                    ),
                    icon: const Icon(Icons.call),
                    label: Text(person.phone),
                  ),
                TextButton(
                  onPressed: _saving
                      ? null
                      : () async {
                          if (await confirmElderAction(
                                context,
                                trf('إلغاء الربط', 'Revoke access'),
                                trf(
                                  'سيفقد هذا الشخص صلاحية عرض بياناتك.',
                                  'This person will lose access to your care data.',
                                ),
                              ) &&
                              context.mounted) {
                            setState(() => _saving = true);
                            await runElderAction(
                              context,
                              () => care.revokeLink(person.linkId),
                            );
                            if (mounted) setState(() => _saving = false);
                          }
                        },
                  child: Text(trf('إلغاء الربط', 'Revoke access')),
                ),
              ],
            ),
          ),
        ElderActionButton(
          label: trf('إصدار رمز ربط', 'Create link code'),
          icon: Icons.link,
          onPressed: () => context.push(Routes.elderLinkCode),
        ),
        Text(
          trf(
            'المعلومات المعروضة تأتي من حسابات الأشخاص المرتبطين فعليًا.',
            'These details come from the accounts actually linked to you.',
          ),
        ),
      ],
    );
  }
}
