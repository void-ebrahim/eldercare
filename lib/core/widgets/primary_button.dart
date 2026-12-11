import 'package:flutter/material.dart' hide Text;

import '../l10n/tr_text.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed; // null = معطّل
  final bool danger;
  final bool outlined;
  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.danger = false,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.danger : AppColors.primary;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
    );
    final child = Text(
      label,
      style: const TextStyle(fontWeight: FontWeight.w700),
    );
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: outlined
          ? OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: color,
                side: BorderSide(color: color),
                shape: shape,
              ),
              child: child,
            )
          : ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.primaryDisabled,
                disabledForegroundColor: Colors.white,
                elevation: 0,
                shape: shape,
              ),
              child: child,
            ),
    );
  }
}
