import 'package:flutter/material.dart';

import '../../../core/auth/auth_actions.dart';
import '../../../core/care/care_scope.dart';
import '../../../core/l10n/app_font_scale.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/widgets/app_card.dart';
import '../widgets/care_data_widgets.dart';

class CaregiverProfileScreen extends StatefulWidget {
  const CaregiverProfileScreen({super.key});
  @override
  State<CaregiverProfileScreen> createState() => _CaregiverProfileScreenState();
}

class _CaregiverProfileScreenState extends State<CaregiverProfileScreen> {
  bool _saving = false;
  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context);
    return CareDataPage(
      title: trf('حسابي', 'My account'),
      requireElder: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 32,
                  child: Icon(Icons.person_outline, size: 36),
                ),
                const SizedBox(height: 12),
                Text(
                  care.profile?.fullName ?? '',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(care.profile?.email ?? ''),
                if (care.snapshot.ownPhone.isNotEmpty)
                  Text(care.snapshot.ownPhone),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: _saving
                      ? null
                      : () async {
                          setState(() => _saving = true);
                          await editOwnProfile(context, care);
                          if (mounted) setState(() => _saving = false);
                        },
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(trf('تعديل بياناتي', 'Edit my details')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            trf('الحسابات المرتبطة', 'Linked accounts'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (care.snapshot.peers.isEmpty) const NoLinkedElder(),
          for (final person in care.snapshot.peers)
            AppCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(person.fullName),
                subtitle: Text(person.relationship),
                trailing: IconButton(
                  tooltip: trf('إلغاء الربط', 'Revoke access'),
                  icon: const Icon(Icons.person_remove_outlined),
                  onPressed: _saving
                      ? null
                      : () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(
                                trf(
                                  'إلغاء ربط الحساب؟',
                                  'Unlink this account?',
                                ),
                              ),
                              content: Text(person.fullName),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: Text(trf('إلغاء', 'Cancel')),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: Text(trf('إلغاء الربط', 'Unlink')),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true && context.mounted) {
                            setState(() => _saving = true);
                            await careAction(
                              context,
                              () => care.revokeLink(person.linkId),
                            );
                            if (mounted) setState(() => _saving = false);
                          }
                        },
                ),
              ),
            ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text(trf('اللغة', 'Language'))),
                    ChoiceChip(
                      label: const Text('العربية'),
                      selected: !AppLocale.isEn,
                      onSelected: (_) {
                        AppLocale.set('ar');
                        setState(() {});
                      },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('English'),
                      selected: AppLocale.isEn,
                      onSelected: (_) {
                        AppLocale.set('en');
                        setState(() {});
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(trf('حجم الخط', 'Font size')),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final (index, label) in [
                      trf('صغير', 'Small'),
                      trf('متوسط', 'Medium'),
                      trf('كبير', 'Large'),
                    ].indexed)
                      ChoiceChip(
                        label: Text(label),
                        selected: AppFontScale.index == index,
                        onSelected: (_) {
                          AppFontScale.set(index);
                          setState(() {});
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => signOutAccount(context),
            icon: const Icon(Icons.logout),
            label: Text(trf('تسجيل الخروج', 'Sign out')),
          ),
        ],
      ),
    );
  }
}
