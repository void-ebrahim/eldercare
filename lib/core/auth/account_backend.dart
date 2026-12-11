import '../models/enums.dart';

class AccountIdentity {
  final String id;
  final String email;
  final String fullName;

  const AccountIdentity({
    required this.id,
    required this.email,
    required this.fullName,
  });
}

class AccountProfile {
  final String id;
  final String email;
  final String fullName;
  final UserRole? role;

  const AccountProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
  });
}

abstract class AccountBackend {
  AccountIdentity? get currentIdentity;
  Stream<AccountIdentity?> get identityChanges;

  Future<void> signIn({required String email, required String password});

  /// Returns true when signup also created an authenticated session.
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
  });

  Future<void> resendConfirmationEmail({required String email});

  Future<AccountProfile> loadProfile(AccountIdentity identity);
  Future<AccountProfile> setRole(UserRole role);
  Future<void> signOut();
}
