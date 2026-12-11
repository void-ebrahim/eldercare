import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:eldercare/core/auth/account_backend.dart';
import 'package:eldercare/core/auth/supabase_account_backend.dart';
import 'package:eldercare/core/auth/supabase_config.dart';
import 'package:eldercare/core/models/enums.dart';

const _userId = '11111111-1111-4111-8111-111111111111';
const _otherUserId = '22222222-2222-4222-8222-222222222222';

class _MemoryPkceStorage extends GotrueAsyncStorage {
  final values = <String, String>{};
  @override
  Future<String?> getItem({required String key}) async => values[key];
  @override
  Future<void> setItem({required String key, required String value}) async {
    values[key] = value;
  }

  @override
  Future<void> removeItem({required String key}) async {
    values.remove(key);
  }
}

Map<String, dynamic> _user({String? name = 'Auth Name'}) => {
  'id': _userId,
  'aud': 'authenticated',
  'role': 'authenticated',
  'email': 'elder@example.test',
  'email_confirmed_at': '2026-12-11T00:00:00Z',
  'created_at': '2026-12-11T00:00:00Z',
  'updated_at': '2026-12-11T00:00:00Z',
  'app_metadata': {
    'provider': 'email',
    'providers': ['email'],
  },
  'user_metadata': {'full_name': ?name},
  'identities': <dynamic>[],
};

String _jwt() {
  String encode(Map<String, dynamic> data) =>
      base64Url.encode(utf8.encode(jsonEncode(data))).replaceAll('=', '');
  return '${encode({'alg': 'HS256', 'typ': 'JWT'})}.'
      '${encode({'sub': _userId, 'exp': 4102444800})}.test-signature';
}

http.Response _json(Object? data, {int status = 200}) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> _session({String? name = 'Auth Name'}) => {
  'access_token': _jwt(),
  'refresh_token': 'test-refresh',
  'expires_in': 3600,
  'token_type': 'bearer',
  'user': _user(name: name),
};

void main() {
  late SupabaseClient client;
  late SupabaseAccountBackend backend;
  late List<http.Request> profileRequests;

  void configure(
    Future<http.Response> Function(http.Request request) handleProfile, {
    String? metadataName = 'Auth Name',
    http.Response Function(http.Request request)? handleAuth,
  }) {
    profileRequests = [];
    client = SupabaseClient(
      'https://example.supabase.co',
      'test-publishable-key',
      authOptions: AuthClientOptions(
        autoRefreshToken: false,
        pkceAsyncStorage: _MemoryPkceStorage(),
      ),
      httpClient: MockClient((request) async {
        late http.Response response;
        if (request.url.path.startsWith('/auth/v1/')) {
          if (handleAuth != null) {
            response = handleAuth(request);
          } else if (request.url.path.endsWith('/logout')) {
            response = http.Response('', 204);
          } else {
            response = _json(_session(name: metadataName));
          }
        } else {
          profileRequests.add(request);
          response = await handleProfile(request);
        }
        return http.Response.bytes(
          response.bodyBytes,
          response.statusCode,
          headers: response.headers,
          request: request,
        );
      }),
    );
    backend = SupabaseAccountBackend(client);
  }

  Future<void> signIn() =>
      backend.signIn(email: 'elder@example.test', password: 'private-password');

  tearDown(() async {
    await client.dispose();
  });

  test(
    'existing profile retains its saved name and role without any write',
    () async {
      configure(
        (request) async => _json([
          {'id': _userId, 'full_name': 'Saved Name', 'role': 'caregiver'},
        ]),
      );
      await signIn();

      final profile = await backend.loadProfile(backend.currentIdentity!);

      expect(profile.fullName, 'Saved Name');
      expect(profile.role, UserRole.caregiver);
      expect(profile.email, 'elder@example.test');
      expect(profileRequests, hasLength(1));
      expect(profileRequests.single.method, 'GET');
      expect(profileRequests.single.url.queryParameters['id'], 'eq.$_userId');
    },
  );

  test(
    'missing profile is inserted for the signed-in user with no credentials',
    () async {
      configure((request) async {
        if (request.method == 'GET') return _json(<dynamic>[]);
        final data = jsonDecode(request.body) as Map<String, dynamic>;
        return _json(data, status: 201);
      });
      await signIn();

      final profile = await backend.loadProfile(backend.currentIdentity!);

      expect(profile.role, isNull);
      expect(profile.fullName, 'Auth Name');
      final insert = profileRequests.singleWhere(
        (request) => request.method == 'POST',
      );
      expect(jsonDecode(insert.body), {
        'id': _userId,
        'full_name': 'Auth Name',
        'role': null,
      });
      expect(insert.body, isNot(contains('private-password')));
      expect(insert.body, isNot(contains('email')));
    },
  );

  test(
    'missing auth name falls back to email when creating the profile',
    () async {
      configure((request) async {
        if (request.method == 'GET') return _json(<dynamic>[]);
        return _json(jsonDecode(request.body), status: 201);
      }, metadataName: null);
      await signIn();

      final profile = await backend.loadProfile(backend.currentIdentity!);

      expect(profile.fullName, 'elder@example.test');
    },
  );

  test(
    'role update writes only the role and filters by the authenticated id',
    () async {
      configure(
        (request) async =>
            _json({'id': _userId, 'full_name': 'Saved Name', 'role': 'elder'}),
      );
      await signIn();

      final profile = await backend.setRole(UserRole.elder);

      final update = profileRequests.single;
      expect(update.method, 'PATCH');
      expect(update.url.queryParameters['id'], 'eq.$_userId');
      expect(jsonDecode(update.body), {'role': 'elder'});
      expect(profile.role, UserRole.elder);
    },
  );

  test(
    'unknown stored role is rejected instead of starting onboarding again',
    () async {
      configure(
        (request) async => _json([
          {'id': _userId, 'full_name': 'Saved Name', 'role': 'admin'},
        ]),
      );
      await signIn();

      await expectLater(
        backend.loadProfile(backend.currentIdentity!),
        throwsFormatException,
      );
      expect(profileRequests.single.method, 'GET');
    },
  );

  test('profile returned for another user is rejected', () async {
    configure(
      (request) async => _json([
        {'id': _otherUserId, 'full_name': 'Other Name', 'role': 'elder'},
      ]),
    );
    await signIn();

    await expectLater(
      backend.loadProfile(backend.currentIdentity!),
      throwsStateError,
    );
  });

  test('signed-out requests cannot read or change any profile', () async {
    configure((request) async => _json(<dynamic>[]));
    const identity = AccountIdentity(
      id: _userId,
      email: 'elder@example.test',
      fullName: 'Name',
    );

    await expectLater(backend.loadProfile(identity), throwsStateError);
    await expectLater(backend.setRole(UserRole.elder), throwsStateError);
    expect(profileRequests, isEmpty);
  });

  test(
    'a forged identity cannot read or create another account profile',
    () async {
      configure((request) async => _json(<dynamic>[]));
      await signIn();
      const identity = AccountIdentity(
        id: _otherUserId,
        email: 'other@example.test',
        fullName: 'Other Name',
      );

      await expectLater(backend.loadProfile(identity), throwsStateError);
      expect(profileRequests, isEmpty);
    },
  );

  test(
    'signup sends only display name as metadata and waits for confirmation',
    () async {
      late Map<String, dynamic> signupBody;
      late http.Request signupRequest;
      configure(
        (request) async => _json(<dynamic>[]),
        handleAuth: (request) {
          signupRequest = request;
          signupBody = jsonDecode(request.body) as Map<String, dynamic>;
          return _json(_user(name: 'New Name'));
        },
      );

      final signedIn = await backend.signUp(
        email: ' new@example.test ',
        password: 'private-password',
        fullName: ' New Name ',
      );

      expect(signedIn, isFalse);
      expect(backend.currentIdentity, isNull);
      expect(signupBody['email'], 'new@example.test');
      expect(signupBody['data'], {'full_name': 'New Name'});
      expect(
        signupRequest.url.queryParameters['redirect_to'],
        SupabaseConfig.emailRedirectTo,
      );
      expect(profileRequests, isEmpty);
    },
  );

  test(
    'invalid credentials propagate the auth error without a profile query',
    () async {
      configure(
        (request) async => _json(<dynamic>[]),
        handleAuth: (request) => _json({
          'code': 'invalid_credentials',
          'msg': 'Invalid login credentials',
        }, status: 400),
      );

      await expectLater(signIn(), throwsA(isA<AuthException>()));
      expect(backend.currentIdentity, isNull);
      expect(profileRequests, isEmpty);
    },
  );

  test(
    'resend uses the hosted confirmation page without creating a session',
    () async {
      late http.Request resend;
      configure(
        (request) async => _json(<dynamic>[]),
        handleAuth: (request) {
          resend = request;
          return _json(<String, dynamic>{});
        },
      );

      await backend.resendConfirmationEmail(email: ' elder@example.test ');

      expect(resend.method, 'POST');
      expect(resend.url.path, '/auth/v1/resend');
      expect(
        resend.url.queryParameters['redirect_to'],
        SupabaseConfig.emailRedirectTo,
      );
      final body = jsonDecode(resend.body) as Map<String, dynamic>;
      expect(body['email'], 'elder@example.test');
      expect(body['type'], 'signup');
      expect(backend.currentIdentity, isNull);
      expect(profileRequests, isEmpty);
    },
  );

  test('resend rate limit errors propagate without authenticating', () async {
    configure(
      (request) async => _json(<dynamic>[]),
      handleAuth: (request) => _json({
        'code': 'over_email_send_rate_limit',
        'msg': 'Email rate limit exceeded',
      }, status: 429),
    );

    await expectLater(
      backend.resendConfirmationEmail(email: 'elder@example.test'),
      throwsA(isA<AuthException>()),
    );

    expect(backend.currentIdentity, isNull);
    expect(profileRequests, isEmpty);
  });
}
