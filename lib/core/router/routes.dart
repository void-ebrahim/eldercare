/// كل مسارات التطبيق في مكان واحد (اتحددت من الاسكرينات).
class Routes {
  Routes._();
  // Both
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const createAccount = '/create-account';
  static const chooseRole = '/choose-role';
  // Elder
  static const elderHome = '/elder/home';
  static const elderMedications = '/elder/medications';
  static const elderMedicationReminder = '/elder/medication-reminder';
  static const elderMedicationEdit = '/elder/medication-edit';
  static const elderSos = '/elder/sos';
  static const elderSosCountdown = '/elder/sos-countdown';
  static const elderProfile = '/elder/profile';
  static const elderMedicalCard = '/elder/medical-card';
  static const elderLinkCode = '/elder/link-code';
  static const elderHealthHistory = '/elder/health-history';
  static const elderLocation = '/elder/location';
  static const elderFamily = '/elder/family';
  static const elderSafeZone = '/elder/safe-zone';
  static const elderQuickCall = '/elder/quick-call';
  // Caregiver
  static const caregiverHome = '/caregiver/home';
  static const caregiverAssistant = '/caregiver/assistant';
  static const caregiverAlerts = '/caregiver/alerts';
  static const caregiverHealth = '/caregiver/health';
  static const caregiverSafeZone = '/caregiver/safe-zone';
  static const caregiverProfile = '/caregiver/profile';
  static const caregiverLinkElder = '/caregiver/link-elder';
  static const caregiverConfirmLink = '/caregiver/confirm-link';
  static const caregiverLinked = '/caregiver/linked';
  static const caregiverElderProfile = '/caregiver/elder-profile';
}
