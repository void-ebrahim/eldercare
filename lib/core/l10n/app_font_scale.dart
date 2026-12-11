import 'package:flutter/material.dart';

/// حجم الخط في التطبيق كله: 0 صغير، 1 متوسط، 2 كبير.
/// غيّريه بـ AppFontScale.set(2). main.dart بيسمع للتغيير ويطبّقه على كل الشاشات.
/// الحفظ بعد إغلاق التطبيق في app_settings.dart.
class AppFontScale {
  AppFontScale._();

  static const factors = [0.9, 1.0, 1.15];
  static final ValueNotifier<int> notifier = ValueNotifier(1);

  static int get index => notifier.value;
  static double get factor => factors[notifier.value];

  static void set(int i) {
    if (i >= 0 && i < factors.length && notifier.value != i) notifier.value = i;
  }
}
