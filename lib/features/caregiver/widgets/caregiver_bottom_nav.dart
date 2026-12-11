import 'package:flutter/material.dart' hide Text;

import '../../../core/l10n/tr_text.dart';

import 'package:go_router/go_router.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

enum CaregiverTab { home, health, alerts, safeZone, profile }

/// شريط التنقل السفلي لشاشات مقدم الرعاية (الرئيسية ← حسابي من اليمين لليسار).
class CaregiverBottomNav extends StatelessWidget {
  final CaregiverTab current;
  const CaregiverBottomNav({super.key, required this.current});

  static const _items = [
    (
      CaregiverTab.home,
      S.navHome,
      Icons.home_outlined,
      Icons.home_rounded,
      Routes.caregiverHome,
    ),
    (
      CaregiverTab.health,
      S.navHealth,
      Icons.favorite_border_rounded,
      Icons.favorite_rounded,
      Routes.caregiverHealth,
    ),
    (
      CaregiverTab.alerts,
      S.navAlerts,
      Icons.notifications_none_rounded,
      Icons.notifications_rounded,
      Routes.caregiverAlerts,
    ),
    (
      CaregiverTab.safeZone,
      S.navSafeZone,
      Icons.location_on_outlined,
      Icons.location_on_rounded,
      Routes.caregiverSafeZone,
    ),
    (
      CaregiverTab.profile,
      S.navProfile,
      Icons.person_outline_rounded,
      Icons.person_rounded,
      Routes.caregiverProfile,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              for (final it in _items)
                Expanded(
                  child: _NavItem(
                    label: it.$2,
                    icon: it.$1 == current ? it.$4 : it.$3,
                    selected: it.$1 == current,
                    onTap: () {
                      if (it.$1 != current) context.go(it.$5);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondary;
    return InkWell(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : null,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
