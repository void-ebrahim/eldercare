import 'package:flutter/material.dart' hide Text;

import '../l10n/tr_text.dart';
import '../theme/app_colors.dart';

enum BadgeKind { success, danger, warning }

class StatusBadge extends StatelessWidget {
  final String text;
  final BadgeKind kind;
  const StatusBadge({
    super.key,
    required this.text,
    this.kind = BadgeKind.success,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (kind) {
      BadgeKind.success => (AppColors.primarySoft, AppColors.primary),
      BadgeKind.danger => (AppColors.dangerSoft, AppColors.danger),
      BadgeKind.warning => (AppColors.warningSoft, const Color(0xFFB7791F)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}
