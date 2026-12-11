import 'package:flutter/material.dart' hide Text;

import '../../../core/l10n/tr_text.dart';

import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_bottom_nav.dart';
import '../elder_strings.dart';
import '../../../core/l10n/translations.dart';

/// رجوع آمن: لو مفيش صفحة قبلها يروح للرئيسية.
void elderBack(BuildContext context) =>
    context.canPop() ? context.pop() : context.go(Routes.elderHome);

/// كارت أبيض بحواف دايرية (بدون margin عشان يتحاذى مع باقي العناصر).
class ElderCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  const ElderCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSpacing.radiusMd);
    return Material(
      color: AppColors.surface,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// زر دايري أبيض (رجوع / تقويم).
class ElderRoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  const ElderRoundButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 20, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

/// شريط علوي: زر رجوع + عنوان في النص + عنصر اختياري في الطرف الآخر.
class ElderTopBar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;
  const ElderTopBar({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ElderRoundButton(
          icon: Icons.arrow_back_rounded, // بيتقلب لوحده في RTL
          onTap: onBack ?? () => elderBack(context),
        ),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
            ],
          ),
        ),
        trailing ?? const SizedBox(width: 40, height: 40),
      ],
    );
  }
}

/// زر كبير (أخضر مليان أو أبيض بإطار) مع أيقونة بعد النص.
class ElderActionButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool outlined;

  /// أخضر فاتح بنص أخضر (زي "عرض على الخريطة").
  final bool tonal;

  /// نص وأيقونة حمرا (زي "تسجيل الخروج").
  final bool danger;
  const ElderActionButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.outlined = false,
    this.tonal = false,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
    );
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
        ),
        if (icon != null) ...[const SizedBox(width: 8), Icon(icon, size: 18)],
      ],
    );
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: outlined
          ? OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: danger
                    ? AppColors.danger
                    : AppColors.textPrimary,
                backgroundColor: AppColors.surface,
                side: const BorderSide(color: AppColors.border),
                shape: shape,
              ),
              child: child,
            )
          : ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: tonal
                    ? AppColors.primarySoft
                    : AppColors.primary,
                foregroundColor: tonal ? AppColors.primary : Colors.white,
                elevation: 0,
                shape: shape,
              ),
              child: child,
            ),
    );
  }
}

/// دايرة الاستغاثة الحمرا بالهالات حواليها (بتنبض بشكل خفيف).
class SosBadge extends StatefulWidget {
  final double size;
  final Widget child;
  const SosBadge({super.key, this.size = 260, required this.child});

  @override
  State<SosBadge> createState() => _SosBadgeState();
}

class _SosBadgeState extends State<SosBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _circle(double d, Color color, [Widget? child]) => Container(
    width: d,
    height: d,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final outer = Color.lerp(AppColors.dangerSoft, AppColors.background, 0.5)!;
    return SizedBox(
      width: s,
      height: s,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, child) => Stack(
          alignment: Alignment.center,
          children: [
            Transform.scale(
              scale: 1 + 0.05 * _c.value,
              child: _circle(s, outer),
            ),
            _circle(s * 0.78, AppColors.dangerSoft),
            _circle(s * 0.58, AppColors.danger, widget.child),
          ],
        ),
      ),
    );
  }
}

/// شريط التنقل السفلي لوضع كبير السن (الرئيسية، التواصل، أدويتي، حسابي).
/// الترتيب = من اليمين لليسار (RTL).
class ElderBottomNav extends StatelessWidget {
  final int current;
  const ElderBottomNav({super.key, required this.current});

  static const _items = [
    NavItemData(Icons.home_rounded, ES.navHome),
    NavItemData(Icons.call_outlined, ES.navCalls),
    NavItemData(Icons.assignment_outlined, ES.navMeds),
    NavItemData(Icons.person_outline_rounded, ES.navProfile),
  ];
  static const _routes = [
    Routes.elderHome,
    Routes.elderQuickCall,
    Routes.elderMedications,
    Routes.elderProfile,
  ];

  @override
  Widget build(BuildContext context) {
    return AppBottomNav(
      items: _items,
      currentIndex: current,
      onTap: (i) {
        if (i != current) context.go(_routes[i]);
      },
    );
  }
}

/// سهم الصف ‹ (ثابت الاتجاه عشان يشاور لليسار في الـRTL).
class ElderChevron extends StatelessWidget {
  const ElderChevron({super.key});

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Icon(
      AppLocale.isEn ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
      size: 22,
      color: AppColors.textSecondary,
    ),
  );
}

/// شارة اختيار صغيرة (حجم الخط / اللغة). [solid] = المختار أخضر غامق بنص أبيض.
class ElderChip extends StatelessWidget {
  final String text;
  final bool selected;
  final bool solid;
  final VoidCallback onTap;
  const ElderChip({
    super.key,
    required this.text,
    required this.selected,
    required this.onTap,
    this.solid = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = !selected
        ? AppColors.surface
        : (solid ? AppColors.primary : AppColors.primarySoft);
    final fg = !selected
        ? AppColors.textPrimary
        : (solid ? Colors.white : AppColors.primary);
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? bg : AppColors.border),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
      ),
    );
  }
}
