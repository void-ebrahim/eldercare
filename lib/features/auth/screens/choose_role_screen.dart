import 'package:flutter/material.dart' hide Text;

import '../../../core/l10n/tr_text.dart';
import '../../../core/auth/auth_scope.dart';
import '../../../core/auth/auth_messages.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/models/enums.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/primary_button.dart';
import '../widgets/app_logo.dart';

class ChooseRoleScreen extends StatefulWidget {
  const ChooseRoleScreen({super.key});
  @override
  State<ChooseRoleScreen> createState() => _ChooseRoleScreenState();
}

class _ChooseRoleScreenState extends State<ChooseRoleScreen> {
  UserRole? _role; // null = الزر معطّل
  bool _saving = false;
  String? _error;

  Future<void> _continue() async {
    if (_saving || _role == null) return;
    final auth = AuthScope.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await auth.setRole(_role!);
    } catch (error) {
      if (mounted) setState(() => _error = authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: AppLogo(size: 44)),
              const SizedBox(height: AppSpacing.lg),
              Text(
                S.chooseRole,
                style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                S.chooseRoleSubtitle,
                style: t.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.lg),
              _RoleCard(
                title: S.roleElder,
                description: S.roleElderDesc,
                image: 'assets/images/role_elder.png',
                selected: _role == UserRole.elder,
                onTap: () {
                  if (!_saving) setState(() => _role = UserRole.elder);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              _RoleCard(
                title: S.roleCaregiver,
                description: S.roleCaregiverDesc,
                image: 'assets/images/role_caregiver.png',
                selected: _role == UserRole.caregiver,
                onTap: () {
                  if (!_saving) setState(() => _role = UserRole.caregiver);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.sync_alt_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(S.roleNote, style: t.bodySmall)),
                  ],
                ),
              ),
              const Spacer(),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: AppColors.danger)),
              PrimaryButton(
                label: _saving
                    ? trf('جارٍ الحفظ...', 'Saving...')
                    : S.continueLabel,
                onPressed: _role == null || _saving ? null : _continue,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String title, description, image;
  final bool selected;
  final VoidCallback onTap;
  const _RoleCard({
    required this.title,
    required this.description,
    required this.image,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return InkWell(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 20,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: t.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              child: Image.asset(
                image,
                width: 64,
                height: 64,
                fit: BoxFit.cover,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
