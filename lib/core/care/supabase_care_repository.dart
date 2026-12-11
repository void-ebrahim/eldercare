import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/enums.dart';
import 'care_models.dart';
import 'care_repository.dart';

class SupabaseCareRepository implements CareRepository {
  final SupabaseClient client;
  SupabaseCareRepository(this.client);
  static const _timeout = Duration(seconds: 20);
  String get _self =>
      client.auth.currentUser?.id ??
      (throw StateError('Please sign in again.'));
  Future<dynamic> _rpc(String name, [Map<String, dynamic> params = const {}]) =>
      client.rpc(name, params: params).timeout(_timeout);
  Map<String, dynamic> _result(dynamic result) {
    final row = Map<String, dynamic>.from(result as Map);
    if (row['error'] != null) {
      throw StateError(switch (row['error']) {
        'rate_limited' => 'Too many attempts. Please wait one minute.',
        'already_linked' => 'This account is already linked.',
        _ => 'This link code is invalid, expired, or already used.',
      });
    }
    return row;
  }

  Future<List<Map<String, dynamic>>> _rows(
    String table,
    String elderId,
    String selfId,
  ) => _pagedRows(
    table,
    selfId: selfId,
    elderId: elderId,
    cursorColumn: table == 'care_medical_cards' || table == 'care_locations'
        ? 'elder_id'
        : 'id',
  );

  Future<List<Map<String, dynamic>>> _pagedRows(
    String table, {
    required String selfId,
    String columns = '*',
    String? elderId,
    List<String>? profileIds,
    bool activeLinks = false,
    String cursorColumn = 'id',
  }) async {
    final rows = <Map<String, dynamic>>[];
    String? cursor;
    while (true) {
      if (_self != selfId) throw StateError('The account changed.');
      var query = client.from(table).select(columns);
      if (elderId != null) query = query.eq('elder_id', elderId);
      if (profileIds != null) query = query.inFilter('id', profileIds);
      if (activeLinks) query = query.isFilter('revoked_at', null);
      if (cursor != null) query = query.gt(cursorColumn, cursor);
      final page = await query
          .order(cursorColumn, ascending: true)
          .range(0, 499)
          .timeout(_timeout);
      if (_self != selfId) throw StateError('The account changed.');
      if (page.isEmpty) return rows;
      final next = page.last[cursorColumn];
      if (next is! String || (cursor != null && next.compareTo(cursor) <= 0)) {
        throw const FormatException('The care data page did not advance.');
      }
      rows.addAll(page);
      cursor = next;
      // A short response can reflect a lower server cap. Stop only at an empty
      // page, and advance by the ordered primary key rather than a row offset.
    }
  }

  @override
  Future<CareSnapshot> load(String selfId, String? elderId) async {
    if (selfId != _self) throw StateError('The account changed.');
    final own = await client
        .from('profiles')
        .select('phone')
        .eq('id', selfId)
        .single()
        .timeout(_timeout);
    final ownPhone = own['phone'] as String? ?? '';
    final links = await _pagedRows(
      'care_links',
      selfId: selfId,
      activeLinks: true,
    );
    final peerIds = links
        .map(
          (l) => l['elder_id'] == selfId
              ? l['caregiver_id'] as String
              : l['elder_id'] as String,
        )
        .toList();
    final peerRows = <Map<String, dynamic>>[];
    // Bound each IN filter as well as the returned pages: a large linked list
    // must not turn into one oversized request URL.
    for (var start = 0; start < peerIds.length; start += 100) {
      final end = start + 100 < peerIds.length ? start + 100 : peerIds.length;
      peerRows.addAll(
        await _pagedRows(
          'profiles',
          selfId: selfId,
          columns: 'id,full_name,phone,role',
          profileIds: peerIds.sublist(start, end),
        ),
      );
    }
    final peers = <CarePerson>[];
    for (final row in peerRows) {
      final link = links.firstWhere(
        (l) => l['elder_id'] == row['id'] || l['caregiver_id'] == row['id'],
      );
      peers.add(
        CarePerson(
          id: row['id'] as String,
          fullName: row['full_name'] as String,
          phone: row['phone'] as String? ?? '',
          role: row['role'] == 'elder' ? UserRole.elder : UserRole.caregiver,
          linkId: link['id'] as String,
          relationship: link['relationship'] as String? ?? '',
        ),
      );
    }
    if (elderId == null) return CareSnapshot(peers: peers, ownPhone: ownPhone);
    if (elderId != selfId && !peers.any((p) => p.id == elderId)) {
      return CareSnapshot(peers: peers, ownPhone: ownPhone);
    }
    final data = await Future.wait([
      _rows('care_medications', elderId, selfId),
      _rows('care_schedules', elderId, selfId),
      _rows('care_doses', elderId, selfId),
      _rows('care_readings', elderId, selfId),
      _rows('care_contacts', elderId, selfId),
      _rows('care_zones', elderId, selfId),
      _rows('care_alerts', elderId, selfId),
      _rows('care_medical_cards', elderId, selfId),
      _rows('care_locations', elderId, selfId),
    ]);
    if (_self != selfId) throw StateError('The account changed.');
    final medications = data[0]
        .map(
          (m) => CareMedication(
            id: m['id'] as String,
            elderId: elderId,
            name: m['name'] as String,
            dosage: m['dosage'] as String,
            instructions: m['instructions'] as String,
            archived: m['archived'] as bool,
            startDate: DateTime.parse(m['start_date'] as String),
            endDate: m['end_date'] == null
                ? null
                : DateTime.parse(m['end_date'] as String),
            createdAt: DateTime.parse(m['created_at'] as String).toLocal(),
            schedules: data[1]
                .where(
                  (s) => s['medication_id'] == m['id'] && s['archived'] != true,
                )
                .map(
                  (s) => CareSchedule(
                    id: s['id'] as String,
                    time: s['time'] as String,
                    weekdays: List<int>.from(s['weekdays'] as List),
                  ),
                )
                .toList(),
          ),
        )
        .toList();
    final card = data[7].isEmpty ? null : data[7].first;
    final loc = data[8].isEmpty ? null : data[8].first;
    final snapshot = CareSnapshot(
      peers: peers,
      ownPhone: ownPhone,
      medications: medications,
      doses: data[2]
          .map(
            (d) => CareDose(
              id: d['id'] as String,
              scheduleId: d['schedule_id'] as String,
              medicationId: d['medication_id'] as String,
              day: DateTime.parse(d['day'] as String),
              status: CareDoseStatus.values.byName(d['status'] as String),
            ),
          )
          .toList(),
      readings:
          data[3]
              .map(
                (r) => CareReading(
                  id: r['id'] as String,
                  elderId: elderId,
                  type: CareReadingType.values.byName(r['type'] as String),
                  value: (r['value'] as num).toDouble(),
                  secondaryValue: (r['secondary_value'] as num?)?.toDouble(),
                  unit: r['unit'] as String,
                  measuredAt: DateTime.parse(r['measured_at'] as String)
                      .toLocal(),
                  notes: r['notes'] as String,
                ),
              )
              .toList()
            ..sort((a, b) => b.measuredAt.compareTo(a.measuredAt)),
      contacts:
          data[4]
              .map(
                (c) => CareContact(
                  id: c['id'] as String,
                  elderId: elderId,
                  name: c['name'] as String,
                  phone: c['phone'] as String,
                  relationship: c['relationship'] as String,
                  priority: c['priority'] as int,
                ),
              )
              .toList()
            ..sort((a, b) => a.priority.compareTo(b.priority)),
      zones: data[5]
          .map(
            (z) => CareZone(
              id: z['id'] as String,
              elderId: elderId,
              name: z['name'] as String,
              latitude: (z['latitude'] as num).toDouble(),
              longitude: (z['longitude'] as num).toDouble(),
              radiusMeters: (z['radius_meters'] as num).toDouble(),
              enabled: z['enabled'] as bool,
            ),
          )
          .toList(),
      alerts:
          data[6]
              .map(
                (a) => CareAlert(
                  id: a['id'] as String,
                  elderId: elderId,
                  kind: CareAlertKind.values.byName(a['kind'] as String),
                  message: a['message'] as String,
                  createdAt: DateTime.parse(a['created_at'] as String)
                      .toLocal(),
                  resolvedAt: a['resolved_at'] == null
                      ? null
                      : DateTime.parse(a['resolved_at'] as String).toLocal(),
                  latitude: (a['latitude'] as num?)?.toDouble(),
                  longitude: (a['longitude'] as num?)?.toDouble(),
                ),
              )
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      medicalCard: card == null
          ? null
          : CareMedicalCard(
              elderId: elderId,
              bloodType: card['blood_type'] as String,
              conditions: card['conditions'] as String,
              allergies: card['allergies'] as String,
              notes: card['notes'] as String,
            ),
      latestLocation: loc == null
          ? null
          : CareLocation(
              latitude: (loc['latitude'] as num).toDouble(),
              longitude: (loc['longitude'] as num).toDouble(),
              accuracy: (loc['accuracy'] as num?)?.toDouble(),
              capturedAt: DateTime.parse(loc['captured_at'] as String)
                  .toLocal(),
            ),
    );
    // Recheck link after the parallel reads: a revocation must clear old peer data.
    if (elderId != selfId) {
      final active = await client
          .from('care_links')
          .select('id')
          .eq('elder_id', elderId)
          .eq('caregiver_id', selfId)
          .isFilter('revoked_at', null)
          .timeout(_timeout);
      if (active.isEmpty) {
        return CareSnapshot(
          peers: peers.where((p) => p.id != elderId).toList(),
          ownPhone: ownPhone,
        );
      }
    }
    return snapshot;
  }

  @override
  Future<CarePerson> previewLink(String code) async {
    final r = _result(await _rpc('care_preview_link', {'code': code.trim()}));
    return CarePerson(
      id: r['id'] as String,
      fullName: r['full_name'] as String,
      role: UserRole.elder,
    );
  }

  @override
  Future<void> redeemLink(String code, String relationship) async {
    _result(
      await _rpc('care_redeem_link', {
        'code': code.trim(),
        'relationship': relationship.trim(),
      }),
    );
  }

  @override
  Future<LinkCode> issueLinkCode() async {
    final r = _result(await _rpc('care_issue_link_code'));
    return LinkCode(
      code: r['code'] as String,
      expiresAt: DateTime.parse(r['expires_at'] as String).toLocal(),
    );
  }

  @override
  Future<void> revokeLink(String linkId) async {
    await _rpc('care_revoke_link', {'link_id': linkId});
  }

  @override
  Future<void> saveMedication(String elderId, CareMedication m) async {
    if (elderId != _self) {
      throw StateError('Only the elder can change medication.');
    }
    await _rpc('care_save_medication', {
      'medication': {
        'id': m.id,
        'name': m.name.trim(),
        'dosage': m.dosage.trim(),
        'instructions': m.instructions.trim(),
        if (m.startDate != null) 'start_date': _date(m.startDate!),
        'end_date': m.endDate == null ? null : _date(m.endDate!),
        'schedules': m.schedules
            .map((s) => {'id': s.id, 'time': s.time, 'weekdays': s.weekdays})
            .toList(),
      },
    });
  }

  @override
  Future<void> archiveMedication(String id) async {
    await _rpc('care_archive_medication', {'medication_id': id});
  }

  @override
  Future<void> recordDose(
    String scheduleId,
    DateTime day,
    CareDoseStatus status,
  ) async {
    final date = _date(day);
    await _rpc('care_record_dose', {
      'schedule_id': scheduleId,
      'dose_day': date,
      'dose_status': status.name,
    });
  }

  String _date(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
  Future<void> _save(
    String table,
    String id,
    Map<String, dynamic> values,
  ) async {
    if (id.isEmpty) {
      await client.from(table).insert(values).timeout(_timeout);
    } else {
      final rows = await client
          .from(table)
          .update(values)
          .eq('id', id)
          .select('id')
          .timeout(_timeout);
      if (rows.isEmpty) {
        throw StateError('This record no longer exists or access was removed.');
      }
    }
  }

  Future<void> _delete(String table, String id) async {
    final rows = await client
        .from(table)
        .delete()
        .eq('id', id)
        .select('id')
        .timeout(_timeout);
    if (rows.isEmpty) {
      throw StateError('This record no longer exists or access was removed.');
    }
  }

  @override
  Future<void> saveMedicalCard(String elderId, CareMedicalCard c) async {
    await client
        .from('care_medical_cards')
        .upsert({
          'elder_id': elderId,
          'blood_type': c.bloodType.trim(),
          'conditions': c.conditions.trim(),
          'allergies': c.allergies.trim(),
          'notes': c.notes.trim(),
        }, onConflict: 'elder_id')
        .timeout(_timeout);
  }

  @override
  Future<void> saveContact(String elderId, CareContact c) =>
      _save('care_contacts', c.id, {
        'elder_id': elderId,
        'name': c.name.trim(),
        'phone': c.phone.trim(),
        'relationship': c.relationship.trim(),
        'priority': c.priority,
      });
  @override
  Future<void> deleteContact(String id) => _delete('care_contacts', id);
  @override
  Future<void> saveReading(String elderId, CareReading r) =>
      _save('care_readings', r.id, {
        'elder_id': elderId,
        'type': r.type.name,
        'value': r.value,
        'secondary_value': r.secondaryValue,
        'unit': r.unit,
        'measured_at': r.measuredAt.toUtc().toIso8601String(),
        'notes': r.notes.trim(),
      });
  @override
  Future<void> deleteReading(String id) => _delete('care_readings', id);
  @override
  Future<void> saveZone(String elderId, CareZone z) =>
      _save('care_zones', z.id, {
        'elder_id': elderId,
        'name': z.name.trim(),
        'latitude': z.latitude,
        'longitude': z.longitude,
        'radius_meters': z.radiusMeters,
        'enabled': z.enabled,
      });
  @override
  Future<void> deleteZone(String id) => _delete('care_zones', id);
  @override
  Future<void> saveLocation(CareLocation l) async {
    await client
        .from('care_locations')
        .upsert({
          'elder_id': _self,
          'latitude': l.latitude,
          'longitude': l.longitude,
          'accuracy': l.accuracy,
          'captured_at': l.capturedAt.toUtc().toIso8601String(),
        }, onConflict: 'elder_id')
        .timeout(_timeout);
  }

  @override
  Future<void> sendSos(String message, CareLocation? l) async {
    await _rpc('care_send_sos', {
      'message': message,
      'latitude': l?.latitude,
      'longitude': l?.longitude,
    });
  }

  @override
  Future<void> resolveAlert(String id) async {
    await _rpc('care_resolve_alert', {'alert_id': id});
  }

  @override
  Future<void> saveOwnProfile(String fullName, String phone) async {
    await client
        .from('profiles')
        .update({'full_name': fullName.trim(), 'phone': phone.trim()})
        .eq('id', _self)
        .select('id')
        .single()
        .timeout(_timeout);
  }
}
