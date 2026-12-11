import 'package:eldercare/core/auth/auth_redirect.dart';
import 'package:eldercare/core/models/enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? redirect(
    String path, {
    bool loading = false,
    bool signedIn = false,
    bool profileError = false,
    UserRole? role,
  }) => authRedirect(
    location: path,
    isLoading: loading,
    isSignedIn: signedIn,
    hasProfileError: profileError,
    role: role,
  );

  test('signed out accounts can only use public routes', () {
    for (final path in [
      '/',
      '/onboarding',
      '/login',
      '/create-account',
      '/verify-email',
    ]) {
      expect(redirect(path), isNull, reason: path);
    }
    for (final path in [
      '/choose-role',
      '/elder/home',
      '/caregiver/home',
      '/account',
    ]) {
      expect(redirect(path), '/login', reason: path);
    }
  });

  test('loading and initial profile failure stay behind the account gate', () {
    expect(redirect('/elder/home', loading: true), '/account');
    expect(redirect('/account', loading: true), isNull);
    expect(
      redirect('/elder/home', signedIn: true, profileError: true),
      '/account',
    );
    expect(redirect('/account', signedIn: true, profileError: true), isNull);
  });

  test('authenticated account without a role must finish onboarding', () {
    expect(redirect('/login', signedIn: true), '/choose-role');
    expect(redirect('/elder/home', signedIn: true), '/choose-role');
    expect(redirect('/caregiver/home', signedIn: true), '/choose-role');
    expect(redirect('/choose-role', signedIn: true), isNull);
  });

  test('saved elder role resumes its home and blocks caregiver routes', () {
    for (final path in [
      '/',
      '/login',
      '/onboarding',
      '/create-account',
      '/choose-role',
      '/verify-email',
      '/account',
      '/caregiver/home',
      '/caregiver/link-elder',
    ]) {
      expect(
        redirect(path, signedIn: true, role: UserRole.elder),
        '/elder/home',
        reason: path,
      );
    }
    expect(
      redirect('/elder/medications', signedIn: true, role: UserRole.elder),
      isNull,
    );
  });

  test('saved caregiver role blocks elder routes', () {
    expect(
      redirect('/elder/profile', signedIn: true, role: UserRole.caregiver),
      '/caregiver/home',
    );
    expect(
      redirect('/login', signedIn: true, role: UserRole.caregiver),
      '/caregiver/home',
    );
    expect(
      redirect('/caregiver/health', signedIn: true, role: UserRole.caregiver),
      isNull,
    );
  });
}
