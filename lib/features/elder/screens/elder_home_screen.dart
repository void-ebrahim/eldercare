import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_scope.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../caregiver/widgets/cg_widgets.dart' show IconCircle;
import '../elder_strings.dart';
import '../widgets/elder_widgets.dart';
import '../../../core/l10n/translations.dart';

/// الرئيسية في وضع كبير السن.
class ElderHomeScreen extends StatelessWidget {
  const ElderHomeScreen({super.key});

  // الترتيب هنا = الترتيب من اليمين لليسار (RTL).
  static const _tiles = [
    (
      Icons.medication_outlined,
      ES.tileMeds,
      Routes.elderMedicationReminder,
      false,
    ),
    (Icons.notifications_active_rounded, ES.tileSos, Routes.elderSos, true),
    (Icons.location_on_rounded, ES.tileLocation, Routes.elderLocation, false),
    (
      Icons.assignment_outlined,
      ES.tileHealthHistory,
      Routes.elderHealthHistory,
      false,
    ),
    (Icons.groups_rounded, ES.tileFamily, Routes.elderFamily, false),
    (
      Icons.verified_user_outlined,
      ES.tileSafeZone,
      Routes.elderSafeZone,
      false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final accountName = AuthScope.of(context).profile?.fullName ?? '';
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // الترحيب + الصورة
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(ES.hello),
                          style: t.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          accountName,
                          style: t.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const UserAvatar(size: 56),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // شريط الاطمئنان
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trf('رعايتك في مكان واحد', 'Your care in one place'),
                      style: t.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.favorite_rounded,
                          size: 14,
                          color: AppColors.danger,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            trf(
                              'راجع أدويتك وبياناتك، وتواصل مع مقدمي الرعاية المرتبطين بك.',
                              'Review your medicines and records, and stay in touch with your linked caregivers.',
                            ),
                            style: t.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // الأزرار الكبيرة
              GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.15,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final tile in _tiles)
                    ElderCard(
                      onTap: () => context.push(tile.$3),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconCircle(
                            icon: tile.$1,
                            size: 44,
                            bg: tile.$4
                                ? AppColors.dangerSoft
                                : AppColors.primarySoft,
                            fg: tile.$4 ? AppColors.danger : AppColors.primary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            tr(tile.$2),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: t.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const ElderBottomNav(current: 0),
    );
  }
}
