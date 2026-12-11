import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/translations.dart';

String? validateAccountEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return trf('البريد الإلكتروني مطلوب', 'Email is required');
  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
    return trf('اكتب بريدًا إلكترونيًا صحيحًا', 'Enter a valid email address');
  }
  return null;
}

String authErrorMessage(Object error) {
  if (error is AuthException) {
    return switch (error.code) {
      'invalid_credentials' => trf(
        'البريد أو كلمة المرور غير صحيحة',
        'Incorrect email or password',
      ),
      'email_not_confirmed' => trf(
        'فعّل بريدك الإلكتروني من رسالة التأكيد أولًا',
        'Confirm your email using the confirmation message first',
      ),
      'user_already_exists' || 'email_exists' => trf(
        'البريد مسجل بالفعل، جرّب تسجيل الدخول',
        'This email is already registered. Try signing in',
      ),
      'weak_password' => trf(
        'استخدم كلمة مرور أقوى من 8 أحرف على الأقل',
        'Use a stronger password with at least 8 characters',
      ),
      'over_email_send_rate_limit' ||
      'over_request_rate_limit' ||
      'rate_limit_exceeded' => trf(
        'طلبات كثيرة، انتظر قليلًا ثم حاول مرة أخرى',
        'Too many requests. Wait a moment and try again',
      ),
      _ => trf(
        'تعذّر إتمام الطلب. راجع البيانات وحاول مرة أخرى',
        'Could not complete the request. Check your details and try again',
      ),
    };
  }
  return trf(
    'تعذّر الاتصال. تأكد من الإنترنت وحاول مرة أخرى',
    'Could not connect. Check your internet connection and try again',
  );
}
