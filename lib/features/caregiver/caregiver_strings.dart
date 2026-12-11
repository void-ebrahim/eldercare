/// نصوص وضع مقدم الرعاية (عربي). لما نضيف الإنجليزي هنحوّلها لملفات ترجمة.
class CS {
  CS._();
  // التنقل
  static const navHome = 'الرئيسية';
  static const navHealth = 'الصحة';
  static const navAlerts = 'التنبيهات';
  static const navSafeZone = 'المنطقة الآمنة';
  static const navProfile = 'حسابي';

  // الرئيسية
  static const followingStatus = 'متابعة حالة';
  static const fine = 'بخير';
  static const map = 'الخريطة';
  static const todayMeds = 'ملخص أدوية اليوم';
  static const taken = 'تم التناول';
  static const waiting = 'منتظر';
  static const lastAlertUnread = 'آخر تنبيه • غير مقروء';
  static const tapToReview = 'اضغط للمراجعة';
  static const callPrefix = 'اتصال بـ';
  static const quickCall = 'مكالمة سريعة';
  static const healthAndReadings = 'الصحة والقياسات';

  // التنبيهات
  static const alertsTitle = 'التنبيهات';
  static const alertsSubtitle = 'اضغط على أي تنبيه لعرض التفاصيل';
  static const filterAll = 'الكل';
  static const filterUnread = 'غير مقروء';
  static const filterEmergency = 'طوارئ';
  static const read = 'مقروء';
  static const unread = 'غير مقروء';
  static const kindEmergency = 'طوارئ';
  static const kindWarning = 'تحذير';
  static const kindInfo = 'معلومات';
  static const noAlerts = 'لا توجد تنبيهات هنا';

  // الصحة
  static const healthTitle = 'الصحة والمتابعة';
  static const vitals = 'القياسات الصحية';
  static const heartRate = 'نبض القلب';
  static const oxygen = 'أكسجين الدم';
  static const steps = 'الخطوات';
  static const sleep = 'النوم';
  static const activity = 'النشاط';
  static const activityLast7 = 'دقائق النشاط خلال 7 أيام (مثال)';
  static const medsStatus = 'حالة الأدوية';
  static const medicalFile = 'الملف الطبي';
  static const viewOnly = 'للعرض فقط';
  static const bloodType = 'فصيلة الدم';
  static const conditions = 'الحالات المرضية';
  static const allergies = 'الحساسية';
  static const medicalNotes = 'ملاحظات طبية';
  static const statusTaken = 'تم تناوله';
  static const statusMissed = 'فائتة';
  static const statusPending = 'قيد الانتظار';

  // المنطقة الآمنة
  static const safeZoneTitle = 'المنطقة الآمنة';
  static const safeZoneSubtitle = 'معاينة الموقع والسياج الجغرافي';
  static const simulateExit = 'محاكاة الخروج';
  static const simulateReturn = 'محاكاة العودة';
  static const insideZone = 'داخل المنطقة الآمنة';
  static const outsideZone = 'خارج المنطقة الآمنة';
  static const add = 'إضافة';
  static const edit = 'تعديل';
  static const delete = 'حذف';

  // الحساب
  static const profileTitle = 'حسابي';
  static const profileSubtitle = 'حساب مقدم الرعاية وإدارة المتابعة';
  static const roleBadge = 'مقدم الرعاية';
  static const editProfile = 'تعديل البيانات الشخصية';
  static const linkedElders = 'كبار السن المرتبطون بالحساب';
  static const linkNewElder = 'ربط حساب كبير سن جديد';
  static const alertSettings = 'إعدادات التنبيهات';
  static const toggleHint = 'تفعيل / إيقاف';
  static const medAlerts = 'تنبيهات الأدوية';
  static const medAlertsDesc = 'عند تأخر أو فوات الجرعة';
  static const zoneAlerts = 'تنبيهات المنطقة الآمنة';
  static const zoneAlertsDesc = 'عند مغادرة النطاق المحدد';
  static const healthAlerts = 'التنبيهات الصحية';
  static const healthAlertsDesc = 'تغيّرات النبض والأكسجين والضغط';
  static const appSettings = 'إعدادات التطبيق';
  static const darkMode = 'الوضع الداكن';
  static const language = 'اللغة';
  static const notificationsMgmt = 'إدارة الإشعارات';
  static const changePassword = 'تغيير كلمة المرور';
  static const logout = 'تسجيل الخروج';

  // الربط
  static const linkTitle = 'ربط كبير السن';
  static const linkEnterCode = 'أدخل رمز الربط المكوّن من 6 أرقام';
  static const linkHowTo =
      'اطلب الرمز من حساب كبير السن: «حسابي» ← «إنشاء رمز ربط».';
  static const linkCodeLabel = 'رمز الربط';
  static const linkExpires = 'تنتهي صلاحية الرمز خلال 15 دقيقة';
  static const linkAccount = 'ربط الحساب';
  static const linkLater = 'يمكنك ربط أكثر من كبير سن لاحقًا.';
  static const linkSecure = 'رمز مؤقت وآمن • الربط يتم بعد تأكيد الهوية';
  static const confirmTitle = 'تأكيد ربط كبير السن';
  static const confirmSubtitle = 'تحقق من بيانات كبير السن قبل تأكيد الربط.';
  static const codeVerified = 'تم التحقق من رمز الربط';
  static const confirmLink = 'تأكيد الربط';
  static const addAnotherElder = '+ إضافة كبير سن آخر';
  static const notYourRelative = 'ليست هذه بيانات قريبك؟';
  static const enterNewCode = 'إدخال رمز جديد';
  static const linkedTitle = 'تم الربط بنجاح';
  static const linkedAccountSafe = 'الحساب مرتبط بأمان';
  static const goHome = 'الانتقال إلى الرئيسية';
  static const manageLinked = 'يمكنك إدارة الحسابات المرتبطة من «حسابي».';
}
