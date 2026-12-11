import 'package:flutter/material.dart' hide Text;

import '../../../core/l10n/tr_text.dart';

import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/auth/auth_messages.dart';
import '../../../core/auth/auth_scope.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../widgets/app_logo.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _id = TextEditingController();
  final _pass = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _id.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    final auth = AuthScope.of(context);
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await auth.signIn(email: _id.text.trim(), password: _pass.text);
    } catch (error) {
      if (!mounted) return;
      if (error is AuthException && error.code == 'email_not_confirmed') {
        context.go(
          '/verify-email?email=${Uri.encodeQueryComponent(_id.text.trim())}',
        );
      } else {
        setState(() => _error = authErrorMessage(error));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const SizedBox(height: AppSpacing.lg),
                const AppLogo(size: 56),
                const SizedBox(height: AppSpacing.md),
                Text(
                  S.welcomeBack,
                  style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  S.loginSubtitle,
                  style: t.bodySmall?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      AppTextField(
                        label: trf('البريد الإلكتروني', 'Email'),
                        controller: _id,
                        keyboardType: TextInputType.emailAddress,
                        validator: validateAccountEmail,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: S.password,
                        hint: S.passwordHint,
                        controller: _pass,
                        isPassword: true,
                        validator: (v) =>
                            (v == null || v.isEmpty) ? S.required : null,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              trf(
                                'تظل مسجلًا حتى تسجيل الخروج',
                                'You stay signed in until you sign out',
                              ),
                              style: t.bodySmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (_error != null) ...[
                        Text(
                          _error!,
                          style: const TextStyle(color: AppColors.danger),
                        ),
                        const SizedBox(height: 12),
                      ],
                      PrimaryButton(
                        label: _submitting
                            ? trf('جارٍ تسجيل الدخول...', 'Signing in...')
                            : S.login,
                        onPressed: _submitting ? null : _submit,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(S.newHere, style: t.bodySmall),
                    TextButton(
                      onPressed: _submitting
                          ? null
                          : () => context.push(Routes.createAccount),
                      child: Text(
                        S.createAccount,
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
