import 'package:flutter/foundation.dart';

import '../auth/account_backend.dart';
import '../models/enums.dart';
import 'care_models.dart';
import 'care_repository.dart';

class CareController extends ChangeNotifier {
  final CareRepository repository;
  CareController(this.repository);
  AccountProfile? profile;
  String? selectedElderId;
  bool loading = false;
  String? error;
  CareSnapshot snapshot = const CareSnapshot();
  int _generation = 0;
  int _accountGeneration = 0;
  bool _disposed = false;
  String? get selfId => profile?.id;
  bool get isElder => profile?.role == UserRole.elder;
  CarePerson? get selectedPerson {
    if (isElder && profile != null) {
      return CarePerson(
        id: profile!.id,
        fullName: profile!.fullName,
        role: UserRole.elder,
      );
    }
    for (final person in snapshot.peers) {
      if (person.id == selectedElderId) return person;
    }
    return null;
  }

  void bindAccount(AccountProfile? account) {
    if (profile?.id != account?.id || profile?.role != account?.role) {
      _generation++;
      _accountGeneration++;
      snapshot = const CareSnapshot();
      selectedElderId = account?.role == UserRole.elder ? account?.id : null;
      error = null;
      loading = false;
    }
    profile = account;
    _notify();
  }

  Future<void> refresh() async {
    final account = profile;
    if (account == null || account.role == null || _disposed) return;
    final generation = ++_generation;
    final target = isElder ? account.id : selectedElderId;
    loading = true;
    error = null;
    _notify();
    try {
      var loaded = await repository.load(account.id, target);
      if (!_current(generation, account.id)) return;
      if (!isElder) {
        final elders = loaded.peers
            .where((p) => p.role == UserRole.elder)
            .toList();
        final selected = elders.any((p) => p.id == target)
            ? target
            : (elders.isEmpty ? null : elders.first.id);
        selectedElderId = selected;
        if (selected == null) {
          loaded = CareSnapshot(peers: loaded.peers, ownPhone: loaded.ownPhone);
        }
        if (selected != null && selected != target) {
          loaded = await repository.load(account.id, selected);
          if (!_current(generation, account.id)) return;
          if (!loaded.peers.any((p) => p.id == selected)) {
            selectedElderId = null;
            loaded = CareSnapshot(
              peers: loaded.peers,
              ownPhone: loaded.ownPhone,
            );
          }
        }
      } else {
        selectedElderId = account.id;
      }
      snapshot = loaded;
    } catch (failure) {
      if (!_current(generation, account.id)) return;
      snapshot = const CareSnapshot();
      if (!isElder) selectedElderId = null;
      error = 'Could not load care data. Check your connection and retry.';
    } finally {
      if (_current(generation, account.id)) {
        loading = false;
        _notify();
      }
    }
  }

  Future<void> selectElder(String id) async {
    if (isElder ||
        !snapshot.peers.any((p) => p.id == id && p.role == UserRole.elder)) {
      throw StateError('Choose an actively linked elder.');
    }
    _generation++;
    selectedElderId = id;
    snapshot = CareSnapshot(peers: snapshot.peers, ownPhone: snapshot.ownPhone);
    _notify();
    await refresh();
  }

  Future<CarePerson> previewLink(String code) => repository.previewLink(code);
  Future<void> redeemLink(String code, String relationship) =>
      _write(() => repository.redeemLink(code, relationship));
  Future<LinkCode> issueLinkCode() => repository.issueLinkCode();
  Future<void> revokeLink(String linkId) async {
    final accountGeneration = _accountGeneration;
    final id = selfId;
    if (id == null) throw StateError('Please sign in again.');
    await repository.revokeLink(linkId);
    if (!_sameAccount(accountGeneration, id)) return;
    // Retire outstanding medical reads as soon as revocation completes.
    _generation++;
    snapshot = const CareSnapshot();
    if (!isElder) selectedElderId = null;
    _notify();
    await refresh();
  }

  String get _elder =>
      selectedElderId ??
      (isElder ? selfId : null) ??
      (throw StateError('Choose an actively linked elder first.'));
  void _owner() {
    if (!isElder || selfId == null) {
      throw StateError('Only the elder can change medical records.');
    }
  }

  Future<void> _write(
    Future<void> Function() action, {
    bool owner = false,
  }) async {
    if (profile == null) throw StateError('Please sign in again.');
    if (owner) _owner();
    final id = selfId;
    final accountGeneration = _accountGeneration;
    await action();
    if (id != null && _sameAccount(accountGeneration, id)) await refresh();
  }

  Future<void> saveMedication(CareMedication medication) =>
      _write(() => repository.saveMedication(_elder, medication), owner: true);
  Future<void> archiveMedication(String id) =>
      _write(() => repository.archiveMedication(id), owner: true);
  Future<void> recordDose(
    String scheduleId,
    DateTime day,
    CareDoseStatus status,
  ) =>
      _write(() => repository.recordDose(scheduleId, day, status), owner: true);
  Future<void> saveMedicalCard(CareMedicalCard card) =>
      _write(() => repository.saveMedicalCard(_elder, card), owner: true);
  Future<void> saveContact(CareContact contact) =>
      _write(() => repository.saveContact(_elder, contact), owner: true);
  Future<void> deleteContact(String id) =>
      _write(() => repository.deleteContact(id), owner: true);
  Future<void> saveReading(CareReading reading) =>
      _write(() => repository.saveReading(_elder, reading), owner: true);
  Future<void> deleteReading(String id) =>
      _write(() => repository.deleteReading(id), owner: true);
  Future<void> saveZone(CareZone zone) => _write(() {
    final target = isElder ? selfId : selectedElderId;
    final accessible =
        isElder ||
        (profile?.role == UserRole.caregiver &&
            snapshot.peers.any(
              (person) => person.id == target && person.role == UserRole.elder,
            ));
    if (zone.elderId.isEmpty || target != zone.elderId || !accessible) {
      throw StateError(
        'The selected elder changed or access was removed. Reopen the safe zone.',
      );
    }
    return repository.saveZone(zone.elderId, zone);
  });
  Future<void> deleteZone(String id) => _write(() => repository.deleteZone(id));
  Future<void> saveLocation(CareLocation location) =>
      _write(() => repository.saveLocation(location), owner: true);
  Future<void> sendSos({String message = '', CareLocation? location}) =>
      _write(() => repository.sendSos(message, location), owner: true);
  Future<void> resolveAlert(String id) =>
      _write(() => repository.resolveAlert(id));
  Future<void> saveOwnProfile(String fullName, String phone) async {
    if (fullName.trim().isEmpty ||
        fullName.trim().length > 120 ||
        phone.trim().length > 40) {
      throw ArgumentError(
        'Use a name of 1 to 120 characters and a phone of up to 40 characters.',
      );
    }
    final id = selfId;
    final accountGeneration = _accountGeneration;
    await _write(() => repository.saveOwnProfile(fullName, phone));
    if (id == null || !_sameAccount(accountGeneration, id)) return;
    final account = profile;
    if (account != null) {
      profile = AccountProfile(
        id: account.id,
        email: account.email,
        fullName: fullName.trim(),
        role: account.role,
      );
      _notify();
    }
  }

  bool _current(int generation, String id) =>
      !_disposed && _generation == generation && selfId == id;
  bool _sameAccount(int generation, String id) =>
      !_disposed && _accountGeneration == generation && selfId == id;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _accountGeneration++;
    super.dispose();
  }
}
