import 'package:go_router/go_router.dart';

import '../auth/auth_controller.dart';
import '../auth/auth_redirect.dart';
import '../../features/auth/screens/account_loading_screen.dart';
import '../../features/auth/screens/email_confirmation_screen.dart';
import '../../features/auth/screens/choose_role_screen.dart';
import '../../features/auth/screens/create_account_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/onboarding_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/caregiver/screens/alerts_screen.dart';
import '../../features/caregiver/screens/caregiver_assistant_screen.dart';
import '../../features/caregiver/screens/caregiver_home_screen.dart';
import '../../features/caregiver/screens/caregiver_profile_screen.dart';
import '../../features/caregiver/screens/caregiver_shell.dart';
import '../../features/caregiver/screens/confirm_link_screen.dart';
import '../../features/caregiver/screens/elder_linked_screen.dart';
import '../../features/caregiver/screens/health_screen.dart';
import '../../features/caregiver/screens/link_elder_screen.dart';
import '../../features/caregiver/screens/safe_zone_screen.dart';
import '../care/care_models.dart';
import '../../features/caregiver/screens/caregiver_elder_profile_screen.dart';
import '../../features/elder/screens/elder_home_screen.dart';
import '../../features/elder/screens/elder_profile_screen.dart';
import '../../features/elder/screens/link_code_screen.dart';
import '../../features/elder/screens/medication_edit_screen.dart';
import '../../features/elder/screens/my_medications_screen.dart';
import '../../features/elder/screens/quick_call_screen.dart';
import '../../features/elder/screens/elder_safe_zone_screen.dart';
import '../../features/elder/screens/medical_card_screen.dart';
import '../../features/elder/screens/family_monitoring_screen.dart';
import '../../features/elder/screens/health_history_screen.dart';
import '../../features/elder/screens/location_tracking_screen.dart';
import '../../features/elder/screens/medication_reminder_screen.dart';
import '../../features/elder/screens/sos_countdown_screen.dart';
import '../../features/elder/screens/sos_screen.dart';
import 'routes.dart';

GoRouter createAppRouter(AuthController auth) => GoRouter(
  initialLocation: Routes.splash,
  refreshListenable: auth,
  redirect: (_, state) => authRedirect(
    location: state.uri.path,
    isLoading: auth.isLoading,
    isSignedIn: auth.isSignedIn,
    hasProfileError: auth.hasProfileError,
    role: auth.profile?.role,
  ),
  routes: [
    GoRoute(path: '/account', builder: (_, _) => const AccountLoadingScreen()),
    GoRoute(
      path: '/verify-email',
      builder: (_, state) => EmailConfirmationScreen(
        email: state.uri.queryParameters['email'] ?? '',
        confirmationJustSent: state.uri.queryParameters['sent'] == '1',
      ),
    ),
    // ---- Auth ----
    GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
    GoRoute(
      path: Routes.onboarding,
      builder: (_, _) => const OnboardingScreen(),
    ),
    GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
    GoRoute(
      path: Routes.createAccount,
      builder: (_, _) => const CreateAccountScreen(),
    ),
    GoRoute(
      path: Routes.chooseRole,
      builder: (_, _) => const ChooseRoleScreen(),
    ),

    // ---- مقدم الرعاية: التبويبات (الترتيب = ترتيب شريط التنقل) ----
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) =>
          CaregiverShell(navigationShell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.caregiverHome,
              builder: (_, _) => const CaregiverHomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.caregiverHealth,
              builder: (_, _) => const HealthScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.caregiverAlerts,
              builder: (_, _) => const AlertsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.caregiverSafeZone,
              builder: (_, _) => const SafeZoneScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.caregiverProfile,
              builder: (_, _) => const CaregiverProfileScreen(),
            ),
          ],
        ),
      ],
    ),
    // ---- مقدم الرعاية: تدفق الربط (شاشات كاملة) ----
    GoRoute(
      path: Routes.caregiverAssistant,
      builder: (_, _) => const CaregiverAssistantScreen(),
    ),
    GoRoute(
      path: Routes.caregiverLinkElder,
      builder: (_, _) => const LinkElderScreen(),
    ),
    GoRoute(
      path: Routes.caregiverConfirmLink,
      builder: (_, _) => const ConfirmLinkScreen(),
    ),
    GoRoute(
      path: Routes.caregiverLinked,
      builder: (_, _) => const ElderLinkedScreen(),
    ),
    GoRoute(
      path: Routes.caregiverElderProfile,
      builder: (_, _) => const CaregiverElderProfileScreen(),
    ),

    // ---- كبير السن ----
    GoRoute(path: Routes.elderHome, builder: (_, _) => const ElderHomeScreen()),
    GoRoute(
      path: Routes.elderMedicationReminder,
      builder: (_, _) => const MedicationReminderScreen(),
    ),
    GoRoute(path: Routes.elderSos, builder: (_, _) => const SosScreen()),
    GoRoute(
      path: Routes.elderSosCountdown,
      builder: (_, _) => const SosCountdownScreen(),
    ),
    GoRoute(
      path: Routes.elderLocation,
      builder: (_, _) => const LocationTrackingScreen(),
    ),
    GoRoute(
      path: Routes.elderHealthHistory,
      builder: (_, _) => const HealthHistoryScreen(),
    ),
    GoRoute(
      path: Routes.elderFamily,
      builder: (_, _) => const FamilyMonitoringScreen(),
    ),
    GoRoute(
      path: Routes.elderSafeZone,
      builder: (_, _) => const ElderSafeZoneScreen(),
    ),
    GoRoute(
      path: Routes.elderProfile,
      builder: (_, _) => const ElderProfileScreen(),
    ),
    GoRoute(
      path: Routes.elderMedicalCard,
      builder: (_, _) => const MedicalCardScreen(),
    ),
    GoRoute(
      path: Routes.elderLinkCode,
      builder: (_, _) => const LinkCodeScreen(),
    ),
    GoRoute(
      path: Routes.elderMedications,
      builder: (_, _) => const MyMedicationsScreen(),
    ),
    GoRoute(
      path: Routes.elderMedicationEdit,
      builder: (_, state) =>
          MedicationEditScreen(initial: state.extra as CareMedication?),
    ),
    GoRoute(
      path: Routes.elderQuickCall,
      builder: (_, _) => const QuickCallScreen(),
    ),
    // ---- كبير السن (لسه) ----
  ],
);
