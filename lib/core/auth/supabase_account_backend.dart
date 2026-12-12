import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/enums.dart';
import 'account_backend.dart';
import 'supabase_config.dart';

class SupabaseAccountBackend implements AccountBackend {
  SupabaseAccountBackend(this._client);

  final SupabaseClient _client;
  static const _requestTimeout = Duration(seconds: 15);
  static const _profileColumns = 'id,full_name,role';

  @override
  AccountIdentity? get currentIdentity {
    final user = _client.auth.currentUser;
    return user == null ? null : _identity(user);
  }

  @override
  Stream<AccountIdentity?> get identityChanges =>
      _client.auth.onAuthStateChange.map((state) {
        final user = state.session?.user;
        return user == null ? null : _identity(user);
      });

  @override
  Future<void> signIn({required String email, required String password}) async {
    await _client.auth
        .signInWithPassword(email: email.trim(), password: password)
        .timeout(_requestTimeout);
  }

  @override
  Future<void> resendConfirmationEmail({required String email}) async {
    await _client.auth
        .resend(
          email: email.trim(),
          type: OtpType.signup,
          emailRedirectTo: SupabaseConfig.emailRedirectTo,
        )
        .timeout(_requestTimeout);
  }

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final name = fullName.trim();
    if (name.isEmpty || name.length > 120) {
      throw ArgumentError.value(
        fullName,
        'fullName',
        'Use 1 to 120 characters',
      );
    }
    final response = await _client.auth
        .signUp(
          email: email.trim(),
          password: password,
          data: {'full_name': name},
          emailRedirectTo: SupabaseConfig.emailRedirectTo,
        )
        .timeout(_requestTimeout);
    return response.session != null;
  }

  @override
  Future<AccountProfile> loadProfile(AccountIdentity identity) async {
    var authenticated = _requireIdentity(identity.id);
    var row = await _readProfile(authenticated.id);
    authenticated = _requireIdentity(identity.id);
    if (row != null) return _profile(row, authenticated);

    // Creation happens only after authentication, including email confirmation.
    // Existing profiles are never upserted: their chosen role must survive login.
    try {
      row = await _client
          .from('profiles')
          .insert({'id': authenticated.id, 'full_name': authenticated.fullName})
          .select(_profileColumns)
          .single()
          .timeout(_requestTimeout);
    } on PostgrestException catch (error) {
      if (error.code != '23505') rethrow;
      // Another authenticated request may have created this same profile.
      _requireIdentity(identity.id);
      row = await _readProfile(identity.id);
      if (row == null) rethrow;
    }
    authenticated = _requireIdentity(identity.id);
    return _profile(row, authenticated);
  }

  @override
  Future<AccountProfile> setRole(UserRole role) async {
    final authenticated = _requireIdentity();
    final result = await _client
        .rpc('care_set_profile_role', params: {'requested_role': role.name})
        .timeout(_requestTimeout);
    if (result is! Map) {
      throw const FormatException(
        'The role update returned an invalid profile.',
      );
    }
    return _profile(
      Map<String, dynamic>.from(result),
      _requireIdentity(authenticated.id),
    );
  }

  @override
  Future<void> signOut() => _client.auth.signOut().timeout(_requestTimeout);

  Future<Map<String, dynamic>?> _readProfile(String id) => _client
      .from('profiles')
      .select(_profileColumns)
      .eq('id', id)
      .maybeSingle()
      .timeout(_requestTimeout);

  AccountIdentity _requireIdentity([String? expectedId]) {
    final identity = currentIdentity;
    if (identity == null || (expectedId != null && identity.id != expectedId)) {
      throw StateError(
        'The authenticated account changed. Please sign in again.',
      );
    }
    return identity;
  }

  AccountProfile _profile(
    Map<String, dynamic> row,
    AccountIdentity authenticated,
  ) {
    if (row['id'] != authenticated.id) {
      throw StateError('The returned profile belongs to a different account.');
    }
    final name = row['full_name'];
    if (name is! String || name.trim().isEmpty || name.length > 120) {
      throw const FormatException('The account profile has an invalid name.');
    }
    final UserRole? role;
    switch (row['role']) {
      case null:
        role = null;
      case 'elder':
        role = UserRole.elder;
      case 'caregiver':
        role = UserRole.caregiver;
      default:
        throw const FormatException('The account profile has an invalid role.');
    }
    return AccountProfile(
      id: authenticated.id,
      email: authenticated.email,
      fullName: name.trim(),
      role: role,
    );
  }

  AccountIdentity _identity(User user) {
    final metadataName = user.userMetadata?['full_name'];
    var name = metadataName is String ? metadataName.trim() : '';
    if (name.isEmpty) name = user.email?.trim() ?? '';
    if (name.isEmpty) name = 'Elder Care user';
    if (name.length > 120) name = name.substring(0, 120);
    return AccountIdentity(
      id: user.id,
      email: user.email ?? '',
      fullName: name,
    );
  }
}
