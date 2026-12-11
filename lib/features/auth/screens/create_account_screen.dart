import 'package:flutter/material.dart' hide Text;

import '../../../core/l10n/tr_text.dart';

import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_messages.dart';
import '../../../core/auth/auth_scope.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../widgets/app_logo.dart';

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});
  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _id = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _id.dispose();
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _req(String? v) =>
      (v == null || v.trim().isEmpty) ? S.required : null;

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    final auth = AuthScope.of(context);
    final email = _id.text.trim();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final signedIn = await auth.signUp(
        email: email,
        password: _pass.text,
        fullName: _name.text.trim(),
      );
      if (mounted && !signedIn) {
        context.go(
          '/verify-email?email=${Uri.encodeQueryComponent(email)}&sent=1',
        );
      }
    } catch (error) {
      if (mounted) setState(() => _error = authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        // في التصميم زر الرجوع على الشمال (actions في الـRTL بتبقى على الشمال)
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _submitting ? null : () => context.go(Routes.login),
              child: Image.asset(
                'assets/images/back_button.png',
                width: 40,
                height: 40,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenPadding,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(child: AppLogo(size: 44)),
                const SizedBox(height: AppSpacing.md),
                Text(
                  S.createAccount,
                  style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  S.createAccountSubtitle,
                  style: t.bodySmall?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: S.fullName,
                  controller: _name,
                  validator: (v) =>
                      _req(v) ??
                      ((v!.trim().length > 120)
                          ? trf('الاسم طويل جدًا', 'Name is too long')
                          : null),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: trf('البريد الإلكتروني', 'Email'),
                  controller: _id,
                  keyboardType: TextInputType.emailAddress,
                  validator: validateAccountEmail,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: S.password,
                  hint: S.passwordMin,
                  controller: _pass,
                  isPassword: true,
                  validator: (v) =>
                      (v == null || v.length < 8) ? S.passwordShort : null,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: S.confirmPassword,
                  hint: S.confirmPasswordHint,
                  controller: _confirm,
                  isPassword: true,
                  validator: (v) => v != _pass.text ? S.passwordMismatch : null,
                ),
                const SizedBox(height: AppSpacing.xl),
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                  const SizedBox(height: 12),
                ],
                PrimaryButton(
                  label: _submitting
                      ? trf('جارٍ إنشاء الحساب...', 'Creating account...')
                      : S.createAccount,
                  onPressed: _submitting ? null : _submit,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(S.haveAccount, style: t.bodySmall),
                    TextButton(
                      onPressed: _submitting
                          ? null
                          : () => context.go(Routes.login),
                      child: Text(
                        S.login,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
