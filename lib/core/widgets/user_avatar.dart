import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// صورة دايرية. لو الصورة مش موجودة في assets بتظهر أيقونة بدلها (مفيش crash).
class UserAvatar extends StatelessWidget {
  final String? asset;
  final double size;
  const UserAvatar({super.key, this.asset, this.size = 52});

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      color: AppColors.primarySoft,
      child: Icon(
        Icons.person_rounded,
        size: size * 0.55,
        color: AppColors.primary,
      ),
    );
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: asset == null
            ? fallback
            : Image.asset(
                asset!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}
