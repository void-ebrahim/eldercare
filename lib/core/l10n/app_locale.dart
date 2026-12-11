import 'package:flutter/material.dart';

/// لغة التطبيق الحالية. غيّريها بـ AppLocale.set('en') أو AppLocale.set('ar').
/// main.dart بيسمع للتغيير ويعيد بناء الشاشات كلها.
/// الحفظ بعد إغلاق التطبيق في app_settings.dart.
class AppLocale {
  AppLocale._();
  static final ValueNotifier<Locale> notifier = ValueNotifier(
    const Locale('ar'),
  );

  static bool get isEn => notifier.value.languageCode == 'en';

  static void set(String code) {
    if (notifier.value.languageCode != code) notifier.value = Locale(code);
  }
}
