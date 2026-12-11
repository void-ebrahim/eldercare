import 'package:flutter/material.dart';

import '../../../core/auth/auth_actions.dart';
import '../../../core/auth/auth_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/widgets/primary_button.dart';

class AccountLoadingScreen extends StatelessWidget {
  const AccountLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: auth.hasProfileError && !auth.isLoading
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        trf(
                          'تعذّر تحميل حسابك. تأكد من اتصال الإنترنت.',
                          'Could not load your account. Check your connection.',
                        ),
                      ),
                      const SizedBox(height: 20),
                      PrimaryButton(
                        label: trf('إعادة المحاولة', 'Retry'),
                        onPressed: auth.refreshProfile,
                      ),
                      TextButton(
                        onPressed: () => signOutAccount(context),
                        child: Text(trf('تسجيل الخروج', 'Sign out')),
                      ),
                    ],
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      ),
    );
  }
}
