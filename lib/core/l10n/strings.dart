import 'translations.dart';

/// نصوص التطبيق العربية في مكان واحد. (لو عايزة تدعمي لغة تانية بعدين، حوّليه لـARB.)
class S {
  S._();
  static const appName = 'ElderCare';
  static const tagline = 'رعاية نابعة من القلب';

  // Onboarding
  static const onb1Title = 'لا تفوّت دوائك اليومي';
  static const onb1Body =
      'يرسل ElderCare تذكيرات واضحة ولطيفة، مع تأكيد بلمسة واحدة. ليصبح تناول أدويتك أسهل كل يوم.';
  static const onb2Title = 'قريبون رغم المسافات';
  static const onb2Body =
      'يساعد ElderCare عائلتك على البقاء متصلة عبر التحديثات الصحية ومشاركة الموقع، ليطمئنوا أحبابًا أينما كانوا.';
  static const next = 'التالي';
  static const startNow = 'ابدأ الآن';

  // Auth
  static const welcomeBack = 'أهلًا بعودتك';
  static const loginSubtitle = 'سجّل دخولك للمتابعة مع ElderCare';
  static const emailOrPhone = 'البريد الإلكتروني أو رقم الهاتف';
  static const password = 'كلمة المرور';
  static const passwordHint = 'أدخل كلمة المرور';
  static const rememberMe = 'تذكّرني';
  static const forgotPassword = 'نسيت كلمة المرور؟';
  static const login = 'تسجيل الدخول';
  static const newHere = 'جديد في ElderCare؟';
  static const createAccount = 'إنشاء حساب';

  static const createAccountSubtitle =
      'انضم إلى ElderCare للتواصل مع عائلتك وبدء الرعاية اليومية.';
  static const fullName = 'الاسم الكامل';
  static const passwordMin = '8 أحرف على الأقل';
  static const confirmPassword = 'تأكيد كلمة المرور';
  static const confirmPasswordHint = 'أعد إدخال كلمة المرور';
  static const haveAccount = 'لديك حساب بالفعل؟';

  static const chooseRole = 'اختر دورك';
  static const chooseRoleSubtitle =
      'اختر نوع حسابك لنقدم لك تجربة تناسب احتياجاتك.';
  static const roleElder = 'كبير السن';
  static const roleElderDesc =
      'استمتع بتذكيرات الأدوية السهلة، واطلب المساعدة بضغطة واحدة، وتواصل مع عائلتك بسهولة.';
  static const roleCaregiver = 'مقدم الرعاية';
  static const roleCaregiverDesc =
      'تابع الأدوية والحالة الصحية لكبير السن، واستقبل التنبيهات لمساعدته والاطمئنان عليه.';
  static const roleNote =
      'يمكنك ربط حسابات العائلة أو تغيير الإعدادات في أي وقت من حسابي.';
  static const continueLabel = 'متابعة';

  // Caregiver bottom navigation
  static const navHome = 'الرئيسية';
  static const navHealth = 'الصحة';
  static const navAlerts = 'التنبيهات';
  static const navSafeZone = 'المنطقة الآمنة';
  static const navProfile = 'حسابي';

  // Caregiver profile
  static const profileTitle = 'حسابي';
  static const caregiverProfileSubtitle = 'حساب مقدم الرعاية وإدارة المتابعة';
  static const caregiverBadge = 'مقدم الرعاية';
  static const editPersonal = 'تعديل البيانات الشخصية';
  static const linkedElders = 'كبار السن المرتبطون بالحساب';
  static String linkedCount(int n) => '$n ${tr('مرتبط')}';
  static const linkNewElder = 'ربط حساب كبير سن جديد';
  static const alertSettings = 'إعدادات التنبيهات';
  static const toggleHint = 'تفعيل / إيقاف';
  static const medAlerts = 'تنبيهات الأدوية';
  static const medAlertsDesc = 'عند تأخر أو فوات الجرعة';
  static const zoneAlerts = 'تنبيهات المنطقة الآمنة';
  static const zoneAlertsDesc = 'عند مغادرة النطاق المحدد';
  static const healthAlerts = 'التنبيهات الصحية';
  static const healthAlertsDesc = 'قراءات النبض والسكر والضغط';
  static const appSettings = 'إعدادات التطبيق';
  static const darkMode = 'الوضع الداكن';
  static const language = 'اللغة';
  static const arabic = 'العربية';
  static const english = 'English';
  static const manageNotifications = 'إدارة الإشعارات';
  static const changePassword = 'تغيير كلمة المرور';
  static const logout = 'تسجيل الخروج';

  // Validation
  static const required = 'هذا الحقل مطلوب';
  static const passwordShort = 'كلمة المرور أقل من 8 أحرف';
  static const passwordMismatch = 'كلمتا المرور غير متطابقتين';
}
