import 'dart:async';

import 'package:eldercare/core/auth/account_backend.dart';
import 'package:eldercare/core/auth/auth_controller.dart';
import 'package:eldercare/core/models/enums.dart';
import 'package:flutter_test/flutter_test.dart';

const _elder = AccountIdentity(
  id: 'elder-id',
  email: 'elder@example.com',
  fullName: 'Elder User',
);
const _caregiver = AccountIdentity(
  id: 'caregiver-id',
  email: 'caregiver@example.com',
  fullName: 'Caregiver User',
);

AccountProfile _profile(AccountIdentity user, [UserRole? role]) =>
    AccountProfile(
      id: user.id,
      email: user.email,
      fullName: user.fullName,
      role: role,
    );

Future<void> _drainEvents() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

// Only the external account boundary is replaced. The controller is real.
class _Backend implements AccountBackend {
  final events = StreamController<AccountIdentity?>.broadcast(sync: true);
  AccountIdentity? identity;
  final profiles = <String, AccountProfile>{};
  Future<AccountProfile> Function(AccountIdentity)? onLoad;
  Future<void> Function()? onSignIn;
  Future<bool> Function()? onSignUp;
  Future<void> Function()? onSignOut;
  Future<AccountProfile> Function(UserRole)? onSetRole;

  void publish(AccountIdentity? value) {
    identity = value;
    events.add(value);
  }

  @override
  AccountIdentity? get currentIdentity => identity;
  @override
  Stream<AccountIdentity?> get identityChanges => events.stream;

  @override
  Future<AccountProfile> loadProfile(AccountIdentity user) async =>
      onLoad != null ? onLoad!(user) : profiles[user.id] ?? _profile(user);

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (onSignIn != null) return onSignIn!();
    publish(_elder);
  }

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async => onSignUp != null ? onSignUp!() : false;

  @override
  Future<AccountProfile> setRole(UserRole role) async {
    if (onSetRole != null) return onSetRole!(role);
    final saved = _profile(identity!, role);
    profiles[identity!.id] = saved;
    return saved;
  }

  @override
  Future<void> signOut() async {
    if (onSignOut != null) return onSignOut!();
    publish(null);
  }

  @override
  Future<void> resendConfirmationEmail({required String email}) async {}
}

void main() {
  late _Backend backend;
  late AuthController controller;

  setUp(() {
    backend = _Backend();
    controller = AuthController(backend);
  });
  tearDown(() async {
    controller.dispose();
    await backend.events.close();
  });

  test(
    'initialization leaves a missing session signed out and ready',
    () async {
      await controller.initialize();

      expect(controller.isLoading, isFalse);
      expect(controller.isSignedIn, isFalse);
      expect(controller.profile, isNull);
      expect(controller.hasProfileError, isFalse);
    },
  );

  test('restored session loads its saved role before becoming ready', () async {
    backend.identity = _elder;
    final profileReady = Completer<AccountProfile>();
    backend.onLoad = (_) => profileReady.future;

    final initialization = controller.initialize();
    await _drainEvents();
    expect(controller.isLoading, isTrue);
    expect(controller.isSignedIn, isTrue);

    profileReady.complete(_profile(_elder, UserRole.elder));
    await initialization;
    expect(controller.isLoading, isFalse);
    expect(controller.profile?.role, UserRole.elder);
  });

  test(
    'failed initial profile read gates the account and retry recovers',
    () async {
      backend.identity = _elder;
      backend.onLoad = (_) async => throw StateError('offline');
      await controller.initialize();

      expect(controller.isSignedIn, isTrue);
      expect(controller.isLoading, isFalse);
      expect(controller.hasProfileError, isTrue);
      expect(controller.profile, isNull);

      backend.onLoad = (_) async => _profile(_elder, UserRole.elder);
      await controller.refreshProfile();
      expect(controller.hasProfileError, isFalse);
      expect(controller.profile?.role, UserRole.elder);
    },
  );

  test(
    'rejected credentials propagate and do not authenticate the user',
    () async {
      await controller.initialize();
      backend.onSignIn = () async => throw StateError('invalid credentials');

      await expectLater(
        controller.signIn(email: _elder.email, password: 'wrong-password'),
        throwsStateError,
      );
      expect(controller.isLoading, isFalse);
      expect(controller.isSignedIn, isFalse);
    },
  );

  test('sign in adopts session and awaits the saved profile', () async {
    await controller.initialize();
    backend.profiles[_elder.id] = _profile(_elder, UserRole.elder);

    await controller.signIn(email: _elder.email, password: 'a-password');

    expect(controller.isLoading, isFalse);
    expect(controller.isSignedIn, isTrue);
    expect(controller.profile?.id, 'elder-id');
    expect(controller.profile?.role, UserRole.elder);
  });

  test(
    'signup requiring confirmation never grants a session or role',
    () async {
      await controller.initialize();

      final authenticated = await controller.signUp(
        email: _elder.email,
        password: 'a-password',
        fullName: _elder.fullName,
      );

      expect(authenticated, isFalse);
      expect(controller.isSignedIn, isFalse);
      expect(controller.profile, isNull);
      expect(controller.isLoading, isFalse);
    },
  );

  test(
    'authenticated signup exposes a profile awaiting role selection',
    () async {
      await controller.initialize();
      backend.onSignUp = () async {
        backend.publish(_elder);
        return true;
      };

      final authenticated = await controller.signUp(
        email: _elder.email,
        password: 'a-password',
        fullName: _elder.fullName,
      );

      expect(authenticated, isTrue);
      expect(controller.isSignedIn, isTrue);
      expect(controller.profile?.id, 'elder-id');
      expect(controller.profile?.role, isNull);
    },
  );

  test(
    'role selection becomes visible only after the backend saves it',
    () async {
      backend.identity = _elder;
      await controller.initialize();
      final saved = Completer<AccountProfile>();
      backend.onSetRole = (_) => saved.future;

      final operation = controller.setRole(UserRole.elder);
      expect(controller.isLoading, isFalse);
      expect(controller.profile?.role, isNull);

      saved.complete(_profile(_elder, UserRole.elder));
      await operation;
      expect(controller.isLoading, isFalse);
      expect(controller.profile?.role, UserRole.elder);
    },
  );

  test(
    'failed role save propagates without granting the selected role',
    () async {
      backend.identity = _elder;
      await controller.initialize();
      backend.onSetRole = (_) async => throw StateError('offline');

      await expectLater(controller.setRole(UserRole.elder), throwsStateError);

      expect(controller.profile?.role, isNull);
      expect(controller.isLoading, isFalse);
    },
  );

  test(
    'sign out clears the account and ignores a late profile result',
    () async {
      backend.identity = _elder;
      final delayedProfile = Completer<AccountProfile>();
      backend.onLoad = (_) => delayedProfile.future;
      final initialization = controller.initialize();
      await _drainEvents();

      await controller.signOut();
      delayedProfile.complete(_profile(_elder, UserRole.elder));
      await initialization;

      expect(controller.isSignedIn, isFalse);
      expect(controller.profile, isNull);
      expect(controller.isLoading, isFalse);
      expect(controller.hasProfileError, isFalse);
    },
  );

  test('new account cannot inherit a previous accounts late profile', () async {
    backend.identity = _elder;
    final oldProfile = Completer<AccountProfile>();
    backend.onLoad = (user) => user.id == _elder.id
        ? oldProfile.future
        : Future.value(_profile(_caregiver, UserRole.caregiver));
    final initialization = controller.initialize();
    await _drainEvents();

    backend.publish(_caregiver);
    await _drainEvents();
    oldProfile.complete(_profile(_elder, UserRole.elder));
    await initialization;

    expect(controller.isSignedIn, isTrue);
    expect(controller.profile?.id, 'caregiver-id');
    expect(controller.profile?.role, UserRole.caregiver);
  });

  test(
    'auth callback defers profile work and shares duplicate pending reads',
    () async {
      await controller.initialize();
      final profileReady = Completer<AccountProfile>();
      var deliveringEvent = false;
      backend.onLoad = (_) {
        expect(deliveringEvent, isFalse);
        return profileReady.future;
      };

      deliveringEvent = true;
      backend.publish(_elder);
      backend.publish(_elder);
      deliveringEvent = false;
      await _drainEvents();
      profileReady.complete(_profile(_elder, UserRole.elder));
      await _drainEvents();

      expect(controller.profile?.role, UserRole.elder);
      expect(controller.isLoading, isFalse);
    },
  );

  test(
    'token refresh failure keeps an already loaded profile usable',
    () async {
      backend.identity = _elder;
      backend.profiles[_elder.id] = _profile(_elder, UserRole.elder);
      await controller.initialize();
      backend.onLoad = (_) async => throw StateError('offline');

      backend.publish(_elder);
      await _drainEvents();

      expect(controller.profile?.role, UserRole.elder);
      expect(controller.hasProfileError, isFalse);
      expect(controller.isLoading, isFalse);
    },
  );

  test('failed sign out retains the current account for retry', () async {
    backend.identity = _elder;
    backend.profiles[_elder.id] = _profile(_elder, UserRole.elder);
    await controller.initialize();
    backend.onSignOut = () async => throw StateError('offline');

    await expectLater(controller.signOut(), throwsStateError);

    expect(controller.isSignedIn, isTrue);
    expect(controller.profile?.role, UserRole.elder);
    expect(controller.isLoading, isFalse);
  });

  test(
    'identity stream failure gates a missing profile and can be retried',
    () async {
      backend.identity = _elder;
      final delayedProfile = Completer<AccountProfile>();
      backend.onLoad = (_) => delayedProfile.future;
      final initialization = controller.initialize();
      await _drainEvents();

      backend.events.addError(StateError('auth connection lost'));

      expect(controller.isSignedIn, isTrue);
      expect(controller.isLoading, isFalse);
      expect(controller.hasProfileError, isTrue);
      expect(controller.profile, isNull);

      backend.onLoad = (_) async => _profile(_elder, UserRole.elder);
      await controller.refreshProfile();
      delayedProfile.complete(_profile(_elder));
      await initialization;

      expect(controller.hasProfileError, isFalse);
      expect(controller.profile?.role, UserRole.elder);
    },
  );

  test('identity stream failure preserves an already loaded profile', () async {
    backend.identity = _elder;
    backend.profiles[_elder.id] = _profile(_elder, UserRole.elder);
    await controller.initialize();

    backend.events.addError(StateError('token refresh failed'));

    expect(controller.isSignedIn, isTrue);
    expect(controller.profile?.role, UserRole.elder);
    expect(controller.hasProfileError, isFalse);
    expect(controller.isLoading, isFalse);
  });

  test(
    'refresh begun during a role save cannot overwrite the saved role',
    () async {
      backend.identity = _elder;
      await controller.initialize();
      final roleSaved = Completer<AccountProfile>();
      final staleRefresh = Completer<AccountProfile>();
      backend.onSetRole = (_) => roleSaved.future;
      backend.onLoad = (_) => staleRefresh.future;

      final roleOperation = controller.setRole(UserRole.elder);
      backend.publish(_elder);
      await _drainEvents();
      roleSaved.complete(_profile(_elder, UserRole.elder));
      await roleOperation;
      staleRefresh.complete(_profile(_elder));
      await _drainEvents();

      expect(controller.profile?.role, UserRole.elder);
      expect(controller.hasProfileError, isFalse);
      expect(controller.isLoading, isFalse);
    },
  );

  test(
    'stream failure during a role save keeps the successful saved role',
    () async {
      backend.identity = _elder;
      await controller.initialize();
      final roleSaved = Completer<AccountProfile>();
      backend.onSetRole = (_) => roleSaved.future;

      final operation = controller.setRole(UserRole.elder);
      backend.events.addError(StateError('token refresh failed'));
      roleSaved.complete(_profile(_elder, UserRole.elder));
      await operation;

      expect(controller.profile?.role, UserRole.elder);
      expect(controller.hasProfileError, isFalse);
      expect(controller.isLoading, isFalse);
    },
  );
}
