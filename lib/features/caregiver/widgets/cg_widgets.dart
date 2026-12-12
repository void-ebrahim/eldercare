import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart' hide Text;

import '../../../core/l10n/tr_text.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// لون بيج فاتح لصفوف جوه الكروت.
const kCardBeige = Color(0xFFFAF5EA);

/// غلاف الشاشات اللي جوه الـNavigation السفلي.
class CgPage extends StatelessWidget {
  final Widget child;
  const CgPage({super.key, required this.child});

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: SingleChildScrollView(
      // CareDataPage wraps CgPage in a RefreshIndicator. Without always
      // scrollable physics a short page (for example, the empty state) cannot
      // be pulled to refresh because its content does not fill the viewport.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        AppSpacing.md,
        AppSpacing.screenPadding,
        AppSpacing.lg,
      ),
      child: child,
    ),
  );
}

/// عنوان الشاشة + سطر فرعي + عنصر على الطرف الآخر (شارة مثلاً).
class CgHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  const CgHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: t.bodySmall?.copyWith(color: AppColors.textSecondary),
                ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// عنوان قسم صغير (القياسات الصحية، النشاط...).
class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w800),
    ),
  );
}

/// دايرة فيها أيقونة (زي أيقونات الكروت).
class IconCircle extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final Color fg;
  final double size;
  const IconCircle({
    super.key,
    required this.icon,
    this.bg = AppColors.primarySoft,
    this.fg = AppColors.primary,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
    child: Icon(icon, size: size * 0.5, color: fg),
  );
}

/// مفتاح التشغيل بشكل التصميم.
class AppSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const AppSwitch({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Switch(
    value: value,
    onChanged: onChanged,
    activeTrackColor: AppColors.primary,
    inactiveTrackColor: AppColors.border,
    thumbColor: const WidgetStatePropertyAll(Colors.white),
    trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
  );
}

/// إطار منقّط (للزر "ربط حساب كبير سن جديد").
class DashedBorderBox extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  const DashedBorderBox({super.key, required this.child, this.onTap});

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DashedPainter(),
    child: InkWell(
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: child,
      ),
    ),
  );
}

class _DashedPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(AppSpacing.radiusSm),
        ),
      );
    for (final PathMetric m in path.computeMetrics()) {
      double d = 0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 5), paint);
        d += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
