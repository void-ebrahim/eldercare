import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:eldercare/core/care/care_models.dart';
import 'package:eldercare/core/care/supabase_care_repository.dart';

const uid = '11111111-1111-4111-8111-111111111111';

class MemoryStorage extends GotrueAsyncStorage {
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

http.Response jsonResponse(Object data, {int status = 200}) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json'},
);
String jwt() {
  String enc(Map<String, dynamic> d) =>
      base64Url.encode(utf8.encode(jsonEncode(d))).replaceAll('=', '');
  return '${enc({'alg': 'HS256'})}.${enc({'sub': uid, 'exp': 4102444800})}.signature';
}

List<Map<String, dynamic>> serverPage(
  http.Request request,
  List<Map<String, dynamic>> rows, {
  int cap = 1000,
}) {
  var filtered = [...rows];
  for (final filter in request.url.queryParametersAll['id'] ?? <String>[]) {
    if (filter.startsWith('gt.')) {
      final cursor = filter.substring(3);
      filtered = filtered
          .where((row) => (row['id'] as String).compareTo(cursor) > 0)
          .toList();
    } else if (filter.startsWith('in.')) {
      final ids = RegExp(r'peer-\d{4}')
          .allMatches(filter)
          .map((match) => match.group(0)!)
          .toSet();
      filtered = filtered.where((row) => ids.contains(row['id'])).toList();
    }
  }
  final descending =
      request.url.queryParameters['order']?.startsWith('id.desc') == true;
  filtered.sort(
    (a, b) => descending
        ? (b['id'] as String).compareTo(a['id'] as String)
        : (a['id'] as String).compareTo(b['id'] as String),
  );
  final offset = int.tryParse(request.url.queryParameters['offset'] ?? '') ?? 0;
  final requested =
      int.tryParse(request.url.queryParameters['limit'] ?? '') ?? cap;
  return filtered.skip(offset).take(requested < cap ? requested : cap).toList();
}

Map<String, dynamic> readingRow(int index) => {
  'id': 'reading-${index.toString().padLeft(4, '0')}',
  'elder_id': uid,
  'type': 'heartRate',
  'value': 70,
  'secondary_value': null,
  'unit': 'bpm',
  'measured_at': '2026-12-11T12:00:00Z',
  'notes': '',
};

void main() {
  late SupabaseClient client;
  late SupabaseCareRepository repo;
  late List<http.Request> requests;
  Future<void> configure(
    Future<http.Response> Function(http.Request) handle,
  ) async {
    requests = [];
    client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      authOptions: AuthClientOptions(
        autoRefreshToken: false,
        pkceAsyncStorage: MemoryStorage(),
      ),
      httpClient: MockClient((request) async {
        final response = request.url.path.startsWith('/auth/v1/')
            ? jsonResponse({
                'access_token': jwt(),
                'refresh_token': 'refresh',
                'expires_in': 3600,
                'token_type': 'bearer',
                'user': {
                  'id': uid,
                  'aud': 'authenticated',
                  'role': 'authenticated',
                  'email': 'elder@example.test',
                  'created_at': '2026-12-11T00:00:00Z',
                  'app_metadata': {},
                  'user_metadata': {},
                  'identities': [],
                },
              })
            : await (() async {
                requests.add(request);
                return handle(request);
              })();
        return http.Response.bytes(
          response.bodyBytes,
          response.statusCode,
          headers: response.headers,
          request: request,
        );
      }),
    );
    repo = SupabaseCareRepository(client);
    await client.auth.signInWithPassword(
      email: 'elder@example.test',
      password: 'password',
    );
  }

  tearDown(() async {
    await client.dispose();
  });
  test(
    'empty real account returns empty collections and saved phone',
    () async {
      await configure(
        (r) async => jsonResponse(
          r.url.path.endsWith('/profiles') ? {'phone': '12345'} : <dynamic>[],
        ),
      );
      final data = await repo.load(uid, uid);
      expect(data.ownPhone, '12345');
      expect(data.peers, isEmpty);
      expect(data.medications, isEmpty);
      expect(data.readings, isEmpty);
      expect(data.latestLocation, isNull);
      expect(data.medicalCard, isNull);
      expect(requests.every((r) => r.method == 'GET'), isTrue);
      for (final r in requests.where(
        (r) =>
            r.url.path.contains('/care_') &&
            !r.url.path.endsWith('/care_links'),
      )) {
        expect(r.url.queryParameters['elder_id'], 'eq.$uid');
      }
    },
  );
  for (final serverCap in [1000, 2]) {
    test(
      'all 1003 health readings survive a server row cap of $serverCap',
      () async {
        final rows = List.generate(1003, readingRow);
        await configure((request) async {
          if (request.url.path.endsWith('/profiles')) {
            return jsonResponse({'phone': '12345'});
          }
          return jsonResponse(
            request.url.path.endsWith('/care_readings')
                ? serverPage(request, rows, cap: serverCap)
                : <dynamic>[],
          );
        });
        final data = await repo.load(uid, uid);
        expect(data.readings, hasLength(1003));
        expect(
          data.readings.map((reading) => reading.id).toSet(),
          hasLength(1003),
        );
        expect(
          data.readings.any((reading) => reading.id == 'reading-0000'),
          isTrue,
        );
        expect(
          data.readings.any((reading) => reading.id == 'reading-1002'),
          isTrue,
        );
        final pages = requests.where(
          (r) => r.url.path.endsWith('/care_readings'),
        );
        expect(pages.length, greaterThan(1));
        expect(
          pages.every(
            (r) => r.url.queryParameters['order']?.startsWith('id.asc') == true,
          ),
          isTrue,
          reason: pages.map((r) => r.url.toString()).join('\n'),
        );
        expect(
          pages.every((r) => r.url.queryParameters['elder_id'] == 'eq.$uid'),
          isTrue,
        );
      },
    );
  }
  test('linked people beyond the first server page remain available', () async {
    final links = List.generate(
      1003,
      (index) => {
        'id': 'link-${index.toString().padLeft(4, '0')}',
        'elder_id': uid,
        'caregiver_id': 'peer-${index.toString().padLeft(4, '0')}',
        'relationship': 'Family',
        'created_at': '2026-12-11T12:00:00Z',
        'revoked_at': null,
      },
    );
    final profiles = List.generate(
      1003,
      (index) => {
        'id': 'peer-${index.toString().padLeft(4, '0')}',
        'full_name': 'Caregiver $index',
        'phone': '',
        'role': 'caregiver',
      },
    );
    await configure((request) async {
      if (request.url.path.endsWith('/profiles')) {
        return jsonResponse(
          request.url.queryParameters['select'] == 'phone'
              ? {'phone': ''}
              : serverPage(request, profiles),
        );
      }
      return jsonResponse(
        request.url.path.endsWith('/care_links')
            ? serverPage(request, links)
            : <dynamic>[],
      );
    });
    final data = await repo.load(uid, uid);
    expect(data.peers, hasLength(1003));
    expect(data.peers.map((person) => person.id).toSet(), hasLength(1003));
    expect(data.peers.last.id, 'peer-1002');
    expect(data.peers.last.linkId, 'link-1002');
    final lookups = requests.where(
      (r) =>
          r.url.path.endsWith('/profiles') &&
          r.url.queryParameters['select'] != 'phone',
    );
    expect(
      lookups.every(
        (r) => r.url.queryParametersAll['id']!.any(
          (filter) => filter.startsWith('in.'),
        ),
      ),
      isTrue,
    );
    expect(lookups.every((r) => r.url.toString().length < 5000), isTrue);
  });
  test(
    'a failed later history page cannot return a successful partial history',
    () async {
      final rows = List.generate(1003, readingRow);
      await configure((request) async {
        if (request.url.path.endsWith('/profiles')) {
          return jsonResponse({'phone': ''});
        }
        if (!request.url.path.endsWith('/care_readings')) {
          return jsonResponse(<dynamic>[]);
        }
        final laterPage =
            request.url.queryParametersAll['id']?.any(
                  (filter) => filter.startsWith('gt.'),
                ) ==
                true ||
            (int.tryParse(request.url.queryParameters['offset'] ?? '') ?? 0) >
                0;
        if (laterPage) {
          return jsonResponse({
            'code': 'XX000',
            'message': 'Read failed',
            'details': null,
            'hint': null,
          }, status: 500);
        }
        return jsonResponse(serverPage(request, rows));
      });
      await expectLater(
        repo.load(uid, uid),
        throwsA(isA<PostgrestException>()),
      );
    },
  );
  test(
    'link preview uses only validated RPC and never lists all profiles',
    () async {
      await configure(
        (r) async => jsonResponse({
          'id': 'elder-id',
          'full_name': 'Linked Elder',
          'role': 'elder',
        }),
      );
      final elder = await repo.previewLink(' abcd ');
      expect(elder.fullName, 'Linked Elder');
      expect(elder.phone, isEmpty);
      expect(requests.single.url.path, '/rest/v1/rpc/care_preview_link');
      expect(jsonDecode(requests.single.body), {'code': 'abcd'});
    },
  );
  test('invalid link error prevents a successful redemption result', () async {
    await configure((r) async => jsonResponse({'error': 'invalid_code'}));
    await expectLater(repo.redeemLink('expired', 'Family'), throwsStateError);
    expect(requests.single.url.path, '/rest/v1/rpc/care_redeem_link');
  });
  test('recorded doses use schedule identity and calendar date', () async {
    await configure((r) async => http.Response('', 204));
    await repo.recordDose(
      'schedule-uuid',
      DateTime(2026, 12, 11, 23),
      CareDoseStatus.taken,
    );
    expect(jsonDecode(requests.single.body), {
      'schedule_id': 'schedule-uuid',
      'dose_day': '2026-12-11',
      'dose_status': 'taken',
    });
  });
  test(
    'medication writes preserve saved schedule ids and plain typed fields',
    () async {
      await configure((r) async => jsonResponse('saved-medication'));
      await repo.saveMedication(
        uid,
        CareMedication(
          id: 'medication-id',
          name: ' Medicine ',
          dosage: 'One tablet',
          startDate: DateTime(2026, 12, 11),
          schedules: const [
            CareSchedule(id: 'schedule-id', time: '08:30', weekdays: [1, 3, 5]),
          ],
        ),
      );
      final med =
          (jsonDecode(requests.single.body) as Map)['medication'] as Map;
      expect(med['name'], 'Medicine');
      expect(med['start_date'], '2026-12-11');
      expect(med['schedules'], [
        {
          'id': 'schedule-id',
          'time': '08:30',
          'weekdays': [1, 3, 5],
        },
      ]);
    },
  );
  test(
    'access removed on an update is reported instead of silently succeeding',
    () async {
      await configure((r) async => jsonResponse(<dynamic>[]));
      await expectLater(
        repo.saveZone(
          uid,
          const CareZone(
            id: 'zone',
            name: 'Home',
            latitude: 30,
            longitude: 31,
            radiusMeters: 100,
          ),
        ),
        throwsStateError,
      );
    },
  );
}
