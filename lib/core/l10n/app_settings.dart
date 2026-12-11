import 'package:shared_preferences/shared_preferences.dart';

import 'app_font_scale.dart';
import 'app_locale.dart';

/// حفظ واسترجاع اللغة وحجم الخط (بيفضلوا بعد إغلاق التطبيق).
class AppSettings {
  AppSettings._();
  static const _kLang = 'app_lang';
  static const _kFont = 'app_font_scale';

  /// نادي عليها مرة واحدة في main() قبل runApp.
  static Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final lang = p.getString(_kLang);
      if (lang == 'ar' || lang == 'en') AppLocale.set(lang!);
      final font = p.getInt(_kFont);
      if (font != null) AppFontScale.set(font);
    } catch (_) {
      // لو فشل التحميل بنكمل بالإعدادات الافتراضية
    }
    // بعد التحميل، أي تغيير بيتحفظ تلقائيًا
    AppLocale.notifier.addListener(_saveLang);
    AppFontScale.notifier.addListener(_saveFont);
  }

  static Future<void> _saveLang() async {
    try {
      (await SharedPreferences.getInstance()).setString(
        _kLang,
        AppLocale.notifier.value.languageCode,
      );
    } catch (_) {}
  }

  static Future<void> _saveFont() async {
    try {
      (await SharedPreferences.getInstance()).setInt(
        _kFont,
        AppFontScale.index,
      );
    } catch (_) {}
  }
}
