import 'dart:async';

import 'package:eldercare/core/auth/account_backend.dart';
import 'package:eldercare/core/auth/auth_controller.dart';
import 'package:eldercare/core/auth/auth_scope.dart';
import 'package:eldercare/core/care/care_controller.dart';
import 'package:eldercare/core/care/care_models.dart';
import 'package:eldercare/core/care/care_repository.dart';
import 'package:eldercare/core/care/care_scope.dart';
import 'package:eldercare/core/l10n/strings.dart';
import 'package:eldercare/core/l10n/translations.dart';
import 'package:eldercare/core/models/enums.dart';
import 'package:eldercare/core/router/app_router.dart';
import 'package:eldercare/core/router/routes.dart';
import 'package:eldercare/core/widgets/primary_button.dart';
import 'package:eldercare/features/auth/screens/account_loading_screen.dart';
import 'package:eldercare/features/auth/screens/choose_role_screen.dart';
import 'package:eldercare/features/auth/screens/create_account_screen.dart';
import 'package:eldercare/features/auth/screens/email_confirmation_screen.dart';
import 'package:eldercare/features/auth/screens/login_screen.dart';
import 'package:eldercare/features/caregiver/screens/caregiver_home_screen.dart';
import 'package:eldercare/features/elder/screens/elder_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _identity = AccountIdentity(
  id: 'own-account-id',
  email: 'own-account@example.com',
  fullName: 'Own Account',
);

AccountProfile _profile([UserRole? role]) => AccountProfile(
  id: _identity.id,
  email: _identity.email,
  fullName: _identity.fullName,
  role: role,
);

// Keep the real controller, router, and screens. Only external account I/O is fake.
class _AccountBackend implements AccountBackend {
  final events = StreamController<AccountIdentity?>.broadcast(sync: true);
  AccountIdentity? identity;
  AccountProfile savedProfile = _profile();
  Future<void> Function()? onSignIn;
  Future<bool> Function()? onSignUp;
  Future<AccountProfile> Function()? onLoad;
  Future<AccountProfile> Function()? onSetRole;
  Future<void> Function()? onResendConfirmation;
  int signInCalls = 0;
  int signUpCalls = 0;
  int resendCalls = 0;
  String? confirmationEmail;

  @override
  Future<void> resendConfirmationEmail({required String email}) async {
    resendCalls++;
    confirmationEmail = email;
    if (onResendConfirmation != null) await onResendConfirmation!();
  }

  @override
  AccountIdentity? get currentIdentity => identity;

  @override
  Stream<AccountIdentity?> get identityChanges => events.stream;

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalls++;
    if (onSignIn != null) await onSignIn!();
  }

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    signUpCalls++;
    return onSignUp != null ? onSignUp!() : false;
  }

  @override
  Future<AccountProfile> loadProfile(AccountIdentity identity) async =>
      onLoad != null ? onLoad!() : savedProfile;

  @override
  Future<AccountProfile> setRole(UserRole role) async =>
      onSetRole != null ? onSetRole!() : _profile(role);

  @override
  Future<void> signOut() async {
    identity = null;
    events.add(null);
  }
}

class _AppHarness {
  final AuthController auth;
  final GoRouter router;
  const _AppHarness(this.auth, this.router);
}

class _EmptyCareRepository implements CareRepository {
  @override
  Future<CareSnapshot> load(String selfId, String? elderId) async =>
      const CareSnapshot();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_AppHarness> _mountApp(
  WidgetTester tester,
  _AccountBackend backend, {
  String? location,
  bool initialize = true,
}) async {
  final previousLocale = AppLocale.notifier.value;
  AppLocale.set('en');
  // Avoid unrelated overflow from the existing fixed-height role screen.
  await tester.binding.setSurfaceSize(const Size(900, 1200));
  final auth = AuthController(backend);
  // The controller defers profile I/O onto the event queue. Let that queue run
  // outside FakeAsync before mounting an already initialized account.
  if (initialize) await tester.runAsync(auth.initialize);
  final care = CareController(_EmptyCareRepository())
    ..bindAccount(auth.profile);
  void bindCare() => care.bindAccount(auth.profile);
  auth.addListener(bindCare);
  final router = createAppRouter(auth);
  if (location != null) router.go(location);

  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
    auth.removeListener(bindCare);
    care.dispose();
    auth.dispose();
    await backend.events.close();
    AppLocale.notifier.value = previousLocale;
    await tester.binding.setSurfaceSize(null);
  });

  await tester.pumpWidget(
    AuthScope(
      controller: auth,
      child: CareScope(
        controller: care,
        child: MaterialApp.router(routerConfig: router),
      ),
    ),
  );
  await tester.pump();
  return _AppHarness(auth, router);
}

Future<void> _pumpPendingNavigation(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

void main() {
  testWidgets(
    'unconfirmed password login opens link confirmation for that email',
    (tester) async {
      final backend = _AccountBackend()
        ..onSignIn = () async => throw const AuthException(
          'Email not confirmed',
          code: 'email_not_confirmed',
        );
      final app = await _mountApp(tester, backend, location: Routes.login);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), _identity.email);
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'strong-password',
      );
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();

      expect(find.byType(EmailConfirmationScreen), findsOneWidget);
      expect(find.text(_identity.email), findsOneWidget);
      expect(app.auth.isSignedIn, isFalse);
    },
  );

  testWidgets(
    'confirmation resend waits sixty seconds before another request',
    (tester) async {
      final backend = _AccountBackend();
      await _mountApp(
        tester,
        backend,
        location: '/verify-email?email=${_identity.email}',
      );
      await tester.pumpAndSettle();
      final resend = find.widgetWithText(
        TextButton,
        'Resend confirmation email',
      );
      expect(resend, findsOneWidget);
      await tester.tap(resend);
      await tester.pumpAndSettle();
      expect(backend.resendCalls, 1);
      expect(
        find.text(
          'Confirmation email requested. Check your email and spam folder.',
        ),
        findsOneWidget,
      );
      expect(find.text('Resend email in 60s'), findsOneWidget);
      await tester.pump(const Duration(seconds: 59));
      expect(find.text('Resend email in 1s'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<TextButton>(resend).onPressed, isNotNull);
      await tester.tap(resend);
      await tester.pump();
      expect(backend.resendCalls, 2);
    },
  );

  testWidgets('confirmation rate limit preserves sign in and delays resend', (
    tester,
  ) async {
    final backend = _AccountBackend()
      ..onResendConfirmation = () async => throw const AuthException(
        'Internal provider detail',
        code: 'over_email_send_rate_limit',
      );
    final app = await _mountApp(
      tester,
      backend,
      location: '/verify-email?email=${_identity.email}',
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(TextButton, 'Resend confirmation email'),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Too many requests. Wait a moment and try again'),
      findsOneWidget,
    );
    expect(find.text('Internal provider detail'), findsNothing);
    expect(find.text('Resend email in 60s'), findsOneWidget);
    expect(app.auth.isSignedIn, isFalse);
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('signup confirmation initially waits before resending', (
    tester,
  ) async {
    final backend = _AccountBackend();
    await _mountApp(
      tester,
      backend,
      location: '/verify-email?email=${_identity.email}&sent=1',
    );
    await tester.pumpAndSettle();
    expect(find.text('Resend email in 60s'), findsOneWidget);
    expect(backend.resendCalls, 0);
    expect(find.byType(TextFormField), findsNothing);
  });

  testWidgets('router keeps a rejected login mounted with its inline error', (
    tester,
  ) async {
    final attempt = Completer<void>();
    final backend = _AccountBackend()..onSignIn = () => attempt.future;
    await _mountApp(tester, backend, location: Routes.login);
    await tester.pumpAndSettle();
    final originalState = tester.state(find.byType(LoginScreen));

    await tester.enterText(find.byType(TextFormField).at(0), _identity.email);
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong-password');
    await tester.tap(find.byType(PrimaryButton));
    await _pumpPendingNavigation(tester);

    expect(backend.signInCalls, 1);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(tester.state(find.byType(LoginScreen)), same(originalState));
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
      isNull,
    );

    attempt.completeError(
      const AuthException('Invalid credentials', code: 'invalid_credentials'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Incorrect email or password'), findsOneWidget);
    expect(tester.state(find.byType(LoginScreen)), same(originalState));
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(0))
          .controller
          ?.text,
      _identity.email,
    );
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
      isNotNull,
    );
  });

  testWidgets('signup without a session routes to email confirmation', (
    tester,
  ) async {
    final attempt = Completer<bool>();
    final backend = _AccountBackend()..onSignUp = () => attempt.future;
    final app = await _mountApp(
      tester,
      backend,
      location: Routes.createAccount,
    );
    await tester.pumpAndSettle();
    const email = 'family+care@example.com';

    await tester.enterText(find.byType(TextFormField).at(0), 'Family Member');
    await tester.enterText(find.byType(TextFormField).at(1), email);
    await tester.enterText(find.byType(TextFormField).at(2), 'strong-password');
    await tester.enterText(find.byType(TextFormField).at(3), 'strong-password');
    await tester.ensureVisible(find.byType(PrimaryButton));
    await tester.tap(find.byType(PrimaryButton));
    await _pumpPendingNavigation(tester);

    expect(backend.signUpCalls, 1);
    expect(find.byType(CreateAccountScreen), findsOneWidget);
    attempt.complete(false);
    await tester.pumpAndSettle();

    expect(find.byType(CreateAccountScreen), findsNothing);
    expect(find.byType(EmailConfirmationScreen), findsOneWidget);
    expect(
      tester
          .widget<EmailConfirmationScreen>(find.byType(EmailConfirmationScreen))
          .email,
      email,
    );
    expect(find.text(email), findsOneWidget);
    expect(app.auth.isSignedIn, isFalse);
    expect(find.byType(ChooseRoleScreen), findsNothing);
  });

  testWidgets('failed role save preserves selection and displays its error', (
    tester,
  ) async {
    final attempt = Completer<AccountProfile>();
    final backend = _AccountBackend()
      ..identity = _identity
      ..onSetRole = () => attempt.future;
    final app = await _mountApp(tester, backend, location: Routes.login);
    await tester.pumpAndSettle();
    expect(find.byType(ChooseRoleScreen), findsOneWidget);
    final originalState = tester.state(find.byType(ChooseRoleScreen));

    await tester.tap(find.text(tr(S.roleElder)));
    await tester.pump();
    await tester.tap(find.byType(PrimaryButton));
    await _pumpPendingNavigation(tester);

    expect(find.byType(ChooseRoleScreen), findsOneWidget);
    expect(tester.state(find.byType(ChooseRoleScreen)), same(originalState));
    attempt.completeError(StateError('offline'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Could not connect. Check your internet connection and try again',
      ),
      findsOneWidget,
    );
    expect(tester.state(find.byType(ChooseRoleScreen)), same(originalState));
    expect(app.auth.profile?.role, isNull);
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
      isNotNull,
    );
  });

  for (final role in UserRole.values) {
    testWidgets('restored ${role.name} account resumes only its own home', (
      tester,
    ) async {
      final profileReady = Completer<AccountProfile>();
      final backend = _AccountBackend()
        ..identity = _identity
        ..onLoad = () => profileReady.future;
      final app = await _mountApp(tester, backend, initialize: false);
      final initialization = app.auth.initialize();
      await _pumpPendingNavigation(tester);
      expect(find.byType(AccountLoadingScreen), findsOneWidget);

      profileReady.complete(_profile(role));
      // Drain the completion in the same fake-clock zone that started the
      // restore before awaiting its Future directly.
      await tester.pump();
      await initialization;
      await tester.pumpAndSettle();

      final ownHome = role == UserRole.elder
          ? find.byType(ElderHomeScreen)
          : find.byType(CaregiverHomeScreen);
      final otherHome = role == UserRole.elder
          ? find.byType(CaregiverHomeScreen)
          : find.byType(ElderHomeScreen);
      expect(ownHome, findsOneWidget);
      expect(otherHome, findsNothing);
      expect(find.byType(LoginScreen), findsNothing);
      expect(find.byType(ChooseRoleScreen), findsNothing);
      expect(app.auth.profile?.id, _identity.id);

      app.router.go(
        role == UserRole.elder ? Routes.caregiverHome : Routes.elderHome,
      );
      await tester.pumpAndSettle();
      expect(ownHome, findsOneWidget);
      expect(otherHome, findsNothing);
    });
  }
}
