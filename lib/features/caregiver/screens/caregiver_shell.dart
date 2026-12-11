import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_bottom_nav.dart';
import '../caregiver_strings.dart';

/// الإطار اللي فيه شريط التنقل السفلي لشاشات مقدم الرعاية.
/// الترتيب هنا = الترتيب من اليمين لليسار (RTL).
class CaregiverShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  const CaregiverShell({super.key, required this.navigationShell});

  static const _items = [
    NavItemData(Icons.home_rounded, CS.navHome),
    NavItemData(Icons.favorite_border_rounded, CS.navHealth),
    NavItemData(Icons.notifications_none_rounded, CS.navAlerts),
    NavItemData(Icons.location_on_outlined, CS.navSafeZone),
    NavItemData(Icons.person_outline_rounded, CS.navProfile),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: AppBottomNav(
        items: _items,
        currentIndex: navigationShell.currentIndex,
        onTap: (i) => navigationShell.goBranch(
          i,
          initialLocation: i == navigationShell.currentIndex,
        ),
      ),
    );
  }
}
