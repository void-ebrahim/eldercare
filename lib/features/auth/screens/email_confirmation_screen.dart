import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/auth/auth_messages.dart';
import '../../../core/auth/auth_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/primary_button.dart';

class EmailConfirmationScreen extends StatefulWidget {
  const EmailConfirmationScreen({
    super.key,
    required this.email,
    this.confirmationJustSent = false,
  });
  final String email;
  final bool confirmationJustSent;

  @override
  State<EmailConfirmationScreen> createState() =>
      _EmailConfirmationScreenState();
}

class _EmailConfirmationScreenState extends State<EmailConfirmationScreen> {
  Timer? _resendTimer;
  int _secondsUntilResend = 0;
  bool _sending = false;
  bool _sent = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.confirmationJustSent) _startResendDelay();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    super.dispose();
  }

  void _startResendDelay() {
    _resendTimer?.cancel();
    _secondsUntilResend = 60;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() => _secondsUntilResend--);
      if (_secondsUntilResend == 0) timer.cancel();
    });
  }

  Future<void> _resend() async {
    if (_sending ||
        _secondsUntilResend > 0 ||
        validateAccountEmail(widget.email) != null) {
      return;
    }
    final auth = AuthScope.of(context);
    setState(() {
      _sending = true;
      _sent = false;
      _error = null;
    });
    try {
      await auth.resendConfirmationEmail(email: widget.email);
      if (!mounted) return;
      setState(() {
        _sent = true;
        _startResendDelay();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = authErrorMessage(error);
        if (error is AuthException &&
            {
              'over_email_send_rate_limit',
              'over_request_rate_limit',
              'rate_limit_exceeded',
            }.contains(error.code)) {
          _startResendDelay();
        }
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(trf('تأكيد البريد الإلكتروني', 'Confirm your email')),
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 24),
            const Icon(Icons.mark_email_read_outlined, size: 64),
            const SizedBox(height: 20),
            Text(
              trf(
                'افتح رسالة التأكيد واضغط «Confirm your email»، ثم ارجع إلى Elder Care وسجّل الدخول بالبريد وكلمة المرور. يمكنك فتح الرسالة على هاتف آخر. راجع الرسائل غير المرغوب فيها أيضًا.',
                'Open the confirmation email and tap “Confirm your email”, then return to Elder Care and sign in with your email and password. You can open the email on another phone. Check your spam folder too.',
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(widget.email, textDirection: TextDirection.ltr),
            const SizedBox(height: 24),
            if (_error != null) ...[
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 12),
            ],
            if (_sent) ...[
              Text(
                trf(
                  'تم طلب رسالة التأكيد. راجع بريدك والرسائل غير المرغوب فيها.',
                  'Confirmation email requested. Check your email and spam folder.',
                ),
              ),
              const SizedBox(height: 12),
            ],
            PrimaryButton(
              label: trf('العودة لتسجيل الدخول', 'Back to sign in'),
              onPressed: () => context.go(Routes.login),
            ),
            TextButton(
              onPressed:
                  _sending ||
                      _secondsUntilResend > 0 ||
                      validateAccountEmail(widget.email) != null
                  ? null
                  : _resend,
              child: Text(
                _sending
                    ? trf('جارٍ الإرسال...', 'Sending...')
                    : _secondsUntilResend > 0
                    ? trf(
                        'إعادة الإرسال بعد $_secondsUntilResend ث',
                        'Resend email in ${_secondsUntilResend}s',
                      )
                    : trf(
                        'إعادة إرسال رسالة التأكيد',
                        'Resend confirmation email',
                      ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
