import 'dart:async';

import 'package:eldercare/core/auth/account_backend.dart';
import 'package:eldercare/core/auth/auth_controller.dart';
import 'package:eldercare/core/auth/auth_scope.dart';
import 'package:eldercare/core/models/enums.dart';
import 'package:eldercare/features/auth/screens/login_screen.dart';
import 'package:eldercare/features/auth/screens/create_account_screen.dart';
import 'package:eldercare/core/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _LoginBackend implements AccountBackend {
  final result = Completer<void>();
  @override
  AccountIdentity? get currentIdentity => null;
  @override
  Stream<AccountIdentity?> get identityChanges => const Stream.empty();
  @override
  Future<void> signIn({required String email, required String password}) =>
      result.future;
  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async => false;
  @override
  Future<AccountProfile> loadProfile(AccountIdentity identity) =>
      throw UnimplementedError();
  @override
  Future<AccountProfile> setRole(UserRole role) => throw UnimplementedError();
  @override
  Future<void> signOut() async {}

  @override
  Future<void> resendConfirmationEmail({required String email}) async {}
}

void main() {
  testWidgets(
    'login waits for credentials result and shows rejection without navigation',
    (tester) async {
      final backend = _LoginBackend();
      final auth = AuthController(backend);
      await auth.initialize();
      await tester.pumpWidget(
        AuthScope(
          controller: auth,
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'elder@example.com',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'wrong-password',
      );
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();
      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
        isNull,
      );
      backend.result.completeError(
        const AuthException('Invalid credentials', code: 'invalid_credentials'),
      );
      await tester.pumpAndSettle();
      expect(find.text('البريد أو كلمة المرور غير صحيحة'), findsOneWidget);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
        isNotNull,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      auth.dispose();
    },
  );

  testWidgets('signup rejects a phone number in the email field', (
    tester,
  ) async {
    final auth = AuthController(_LoginBackend());
    await auth.initialize();
    await tester.pumpWidget(
      AuthScope(
        controller: auth,
        child: const MaterialApp(home: CreateAccountScreen()),
      ),
    );
    await tester.enterText(find.byType(TextFormField).at(0), 'Elder User');
    await tester.enterText(find.byType(TextFormField).at(1), '01012345678');
    await tester.enterText(find.byType(TextFormField).at(2), 'strong-password');
    await tester.enterText(find.byType(TextFormField).at(3), 'strong-password');
    await tester.ensureVisible(find.byType(PrimaryButton));
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    expect(find.text('اكتب بريدًا إلكترونيًا صحيحًا'), findsOneWidget);
    expect(find.byType(CreateAccountScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    auth.dispose();
  });
}
