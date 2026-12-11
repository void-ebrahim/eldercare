import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_actions.dart';
import '../../../core/auth/auth_scope.dart';
import '../../../core/care/care_scope.dart';
import '../../../core/l10n/app_font_scale.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/user_avatar.dart';
import '../widgets/elder_widgets.dart';
import '../widgets/real_data_widgets.dart';

class ElderProfileScreen extends StatelessWidget {
  const ElderProfileScreen({super.key});
  Future<void> _edit(BuildContext context) async {
    final care = CareScope.of(context), auth = AuthScope.of(context);
    final saved = await showElderEditor(
      context,
      title: trf('تعديل الحساب', 'Edit account'),
      fields: [
        ElderField(
          'name',
          trf('الاسم', 'Name'),
          initial: care.profile?.fullName ?? '',
          required: true,
        ),
        ElderField(
          'phone',
          trf('رقم الهاتف (اختياري)', 'Phone number (optional)'),
          initial: care.snapshot.ownPhone,
          keyboardType: TextInputType.phone,
          validate: (v) =>
              v.isEmpty || RegExp(r'^\+?[\d\s()\-]{5,25}$').hasMatch(v)
              ? null
              : trf('أدخل رقم هاتف صحيحًا', 'Enter a valid phone number'),
        ),
      ],
      onSave: (v) => care.saveOwnProfile(v['name']!, v['phone']!),
    );
    if (saved) await auth.refreshProfile();
  }

  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context);
    return ElderContentPage(
      title: trf('حسابي', 'My account'),
      bottomIndex: 3,
      back: false,
      loading: care.loading,
      error: care.error,
      onRefresh: care.refresh,
      children: [
        ElderCard(
          child: Column(
            children: [
              const UserAvatar(size: 72),
              Text(
                care.profile?.fullName ?? '',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Text(care.profile?.email ?? ''),
              if (care.snapshot.ownPhone.isNotEmpty)
                Text(care.snapshot.ownPhone, textDirection: TextDirection.ltr),
              TextButton.icon(
                onPressed: () => _edit(context),
                icon: const Icon(Icons.edit_outlined),
                label: Text(trf('تعديل بياناتي', 'Edit my details')),
              ),
            ],
          ),
        ),
        for (final item in [
          (
            Icons.medical_information_outlined,
            trf('البطاقة الطبية', 'Medical card'),
            Routes.elderMedicalCard,
          ),
          (
            Icons.groups_outlined,
            trf(
              'مقدمو الرعاية المرتبطون (${care.snapshot.peers.length})',
              'Linked caregivers (${care.snapshot.peers.length})',
            ),
            Routes.elderFamily,
          ),
          (
            Icons.link,
            trf('إنشاء رمز ربط', 'Create link code'),
            Routes.elderLinkCode,
          ),
        ])
          ElderCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(item.$1),
              title: Text(item.$2),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(item.$3),
            ),
          ),
        ElderCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                trf('الساعة والأجهزة', 'Watch and devices'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                trf(
                  'لا توجد أجهزة متصلة. القياسات المتاحة تُضاف يدويًا من السجل الصحي. ربط ساعة حقيقية يحتاج تكاملًا خاصًا بجهاز مدعوم.',
                  'No device is connected. Readings are entered manually in health history. Connecting a real watch requires integration with supported hardware.',
                ),
              ),
            ],
          ),
        ),
        ElderCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(trf('حجم الخط', 'Text size')),
              ValueListenableBuilder<int>(
                valueListenable: AppFontScale.notifier,
                builder: (context, index, _) => Wrap(
                  spacing: 8,
                  children: [
                    for (var i = 0; i < 3; i++)
                      ChoiceChip(
                        label: Text(
                          [
                            trf('صغير', 'Small'),
                            trf('متوسط', 'Medium'),
                            trf('كبير', 'Large'),
                          ][i],
                        ),
                        selected: index == i,
                        onSelected: (_) => AppFontScale.set(i),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(trf('اللغة', 'Language')),
              ValueListenableBuilder<Locale>(
                valueListenable: AppLocale.notifier,
                builder: (context, locale, _) => Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('العربية'),
                      selected: locale.languageCode == 'ar',
                      onSelected: (_) => AppLocale.set('ar'),
                    ),
                    ChoiceChip(
                      label: const Text('English'),
                      selected: locale.languageCode == 'en',
                      onSelected: (_) => AppLocale.set('en'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        ElderActionButton(
          label: trf('تسجيل الخروج', 'Sign out'),
          icon: Icons.logout,
          outlined: true,
          danger: true,
          onPressed: () => signOutAccount(context),
        ),
      ],
    );
  }
}
