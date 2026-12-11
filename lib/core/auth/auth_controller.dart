import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/enums.dart';
import 'account_backend.dart';

class AuthController extends ChangeNotifier {
  final AccountBackend backend;

  AuthController(this.backend);

  AccountIdentity? _identity;
  AccountProfile? _profile;
  StreamSubscription<AccountIdentity?>? _subscription;
  Future<void>? _initialization;
  Future<void>? _profileRequest;
  bool _initializing = true;
  bool _profileLoading = false;
  bool _hasProfileError = false;
  bool _disposed = false;
  int _generation = 0;
  int _identityGeneration = 0;

  /// Submission progress belongs to the form. Only session restoration and a
  /// missing profile need to move the router to the account loading screen.
  bool get isLoading => _initializing || _profileLoading;
  bool get isSignedIn => _identity != null;
  AccountProfile? get profile => _profile;
  bool get hasProfileError => _hasProfileError;

  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    _subscription = backend.identityChanges.listen(
      (identity) {
        // _adoptIdentity schedules the read on the event queue. Auth callbacks
        // must return before making another request through the auth client.
        unawaited(_adoptIdentity(identity, refresh: true));
      },
      onError: (Object error, StackTrace stackTrace) {
        if (_disposed) return;
        _generation++;
        _profileRequest = null;
        _initializing = false;
        _profileLoading = false;
        _hasProfileError = _identity != null && _profile == null;
        _notify();
      },
    );
    await _adoptIdentity(backend.currentIdentity);
  }

  Future<void> refreshProfile() =>
      _adoptIdentity(backend.currentIdentity, refresh: true);

  Future<void> signIn({required String email, required String password}) async {
    await backend.signIn(email: email, password: password);
    if (!_disposed) await _adoptIdentity(backend.currentIdentity);
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final authenticated = await backend.signUp(
      email: email,
      password: password,
      fullName: fullName,
    );
    if (authenticated && !_disposed) {
      await _adoptIdentity(backend.currentIdentity);
    }
    return authenticated;
  }

  Future<void> resendConfirmationEmail({required String email}) =>
      backend.resendConfirmationEmail(email: email.trim());

  Future<void> setRole(UserRole role) async {
    final identity = _identity;
    if (identity == null) throw StateError('Sign in before choosing a role.');

    // A background refresh started before this write must not replace its
    // result with an older role once the write has completed.
    final identityGeneration = _identityGeneration;
    _generation++;
    _profileRequest = null;
    _profileLoading = false;
    final saved = await backend.setRole(role);
    if (_disposed ||
        identityGeneration != _identityGeneration ||
        _identity?.id != identity.id) {
      return;
    }
    if (saved.id != identity.id) {
      throw StateError('The saved profile does not belong to this account.');
    }
    // A same-account auth event can have started a refresh during the save.
    // Its read may still contain the old role, so retire that generation too.
    _generation++;
    _profileRequest = null;
    _profileLoading = false;
    _initializing = false;
    _profile = saved;
    _hasProfileError = false;
    _notify();
  }

  Future<void> signOut() async {
    await backend.signOut();
    if (!_disposed) await _adoptIdentity(backend.currentIdentity);
  }

  Future<void> _adoptIdentity(
    AccountIdentity? identity, {
    bool refresh = false,
  }) {
    if (_disposed) return Future<void>.value();
    final changed = identity?.id != _identity?.id;
    if (changed) {
      _generation++;
      _identityGeneration++;
      _profileRequest = null;
      _profile = null;
      _hasProfileError = false;
      _profileLoading = false;
    }
    _identity = identity;

    if (identity == null) {
      // Invalidate even an event queued by a previous signed-in session.
      _initializing = false;
      _notify();
      return Future<void>.value();
    }
    final pending = _profileRequest;
    if (pending != null) return pending;
    if (!refresh && _profile != null) {
      _initializing = false;
      _notify();
      return Future<void>.value();
    }

    final generation = _generation;
    _profileLoading = _profile == null;
    _hasProfileError = false;
    _notify();
    final request = Future<void>(() async {
      if (!_isCurrent(generation, identity.id)) return;
      try {
        final loaded = await backend.loadProfile(identity);
        if (!_isCurrent(generation, identity.id)) return;
        if (loaded.id != identity.id) {
          throw StateError('The profile does not belong to this account.');
        }
        _profile = loaded;
        _hasProfileError = false;
      } catch (_) {
        if (!_isCurrent(generation, identity.id)) return;
        // A token refresh can fail while the saved profile is still usable.
        // An initial failure must instead block access until a retry succeeds.
        _hasProfileError = _profile == null;
      } finally {
        if (_isCurrent(generation, identity.id)) {
          _profileRequest = null;
          _initializing = false;
          _profileLoading = false;
          _notify();
        }
      }
    });
    _profileRequest = request;
    return request;
  }

  bool _isCurrent(int generation, String id) =>
      !_disposed && generation == _generation && _identity?.id == id;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _identityGeneration++;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
