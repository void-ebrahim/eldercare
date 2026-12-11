import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:eldercare/core/auth/account_backend.dart';
import 'package:eldercare/core/care/care_controller.dart';
import 'package:eldercare/core/care/care_models.dart';
import 'package:eldercare/core/care/care_repository.dart';
import 'package:eldercare/core/models/enums.dart';

const elder = AccountProfile(
  id: 'elder',
  email: 'elder@example.test',
  fullName: 'Elder',
  role: UserRole.elder,
);
const caregiver = AccountProfile(
  id: 'caregiver',
  email: 'care@example.test',
  fullName: 'Caregiver',
  role: UserRole.caregiver,
);
const peer = CarePerson(
  id: 'elder',
  fullName: 'Elder',
  role: UserRole.elder,
  linkId: 'link',
);

class Repository extends Fake implements CareRepository {
  Future<CareSnapshot> Function(String, String?)? onLoad;
  int saves = 0;
  String? savedZoneElder;
  Object? writeError;
  @override
  Future<CareSnapshot> load(String self, String? target) async =>
      onLoad != null ? onLoad!(self, target) : const CareSnapshot();
  @override
  Future<void> saveContact(String id, CareContact c) async {
    if (writeError != null) throw writeError!;
    saves++;
  }

  @override
  Future<void> saveZone(String id, CareZone z) async {
    saves++;
    savedZoneElder = id;
  }
}

void main() {
  late Repository repo;
  late CareController care;
  setUp(() {
    repo = Repository();
    care = CareController(repo);
  });
  tearDown(() => care.dispose());
  test('refresh preserves an empty account rather than demo records', () async {
    care.bindAccount(elder);
    await care.refresh();
    expect(care.snapshot.medications, isEmpty);
    expect(care.error, isNull);
    expect(care.loading, isFalse);
    expect(care.selectedElderId, 'elder');
  });
  test(
    'signout immediately clears private data and ignores slow reads',
    () async {
      final loaded = Completer<CareSnapshot>();
      repo.onLoad = (_, _) => loaded.future;
      care.bindAccount(elder);
      final pending = care.refresh();
      care.bindAccount(null);
      loaded.complete(
        const CareSnapshot(
          contacts: [CareContact(name: 'Private', phone: '123')],
        ),
      );
      await pending;
      expect(care.snapshot.contacts, isEmpty);
      expect(care.selfId, isNull);
      expect(care.loading, isFalse);
    },
  );
  test(
    'failed refresh hides stale medical information and exposes retry error',
    () async {
      care.bindAccount(elder);
      repo.onLoad = (_, _) async => throw StateError('offline');
      await care.refresh();
      expect(care.error, isNotNull);
      expect(care.loading, isFalse);
      expect(care.snapshot.contacts, isEmpty);
    },
  );
  test('caregiver automatically loads the first real linked elder', () async {
    final targets = <String?>[];
    repo.onLoad = (self, target) async {
      targets.add(target);
      return const CareSnapshot(peers: [peer]);
    };
    care.bindAccount(caregiver);
    await care.refresh();
    expect(care.selectedPerson?.id, 'elder');
    expect(targets, [null, 'elder']);
  });
  test(
    'a missing revoked elder clears selection and medical snapshot',
    () async {
      repo.onLoad = (_, _) async => const CareSnapshot(peers: [peer]);
      care.bindAccount(caregiver);
      await care.refresh();
      repo.onLoad = (_, _) async => const CareSnapshot();
      await care.refresh();
      expect(care.selectedElderId, isNull);
      expect(care.selectedPerson, isNull);
    },
  );
  test(
    'caregiver cannot save elder medical records through the controller',
    () async {
      care.bindAccount(caregiver);
      await expectLater(
        care.saveContact(const CareContact(name: 'Name', phone: '123')),
        throwsStateError,
      );
      expect(repo.saves, 0);
    },
  );
  test('successful elder contact write refreshes actual stored data', () async {
    care.bindAccount(elder);
    await care.saveContact(const CareContact(name: 'Name', phone: '123'));
    expect(repo.saves, 1);
    expect(care.loading, isFalse);
  });

  test(
    'an editor for a revoked elder cannot save into the next linked elder',
    () async {
      const secondPeer = CarePerson(
        id: 'elder-b',
        fullName: 'Second elder',
        role: UserRole.elder,
        linkId: 'link-b',
      );
      repo.onLoad = (_, _) async =>
          const CareSnapshot(peers: [peer, secondPeer]);
      care.bindAccount(caregiver);
      await care.refresh();
      expect(care.selectedElderId, peer.id);
      const staleZone = CareZone(
        elderId: 'elder',
        name: 'Original elder home',
        latitude: 30,
        longitude: 31,
        radiusMeters: 100,
      );
      // A refresh after revocation automatically selects the remaining linked elder.
      repo.onLoad = (_, _) async => const CareSnapshot(peers: [secondPeer]);
      await care.refresh();
      expect(care.selectedElderId, secondPeer.id);
      await expectLater(care.saveZone(staleZone), throwsStateError);
      expect(repo.saves, 0);
      expect(repo.savedZoneElder, isNull);
      await care.saveZone(
        const CareZone(
          elderId: 'elder-b',
          name: 'Second elder home',
          latitude: 30,
          longitude: 31,
          radiusMeters: 100,
        ),
      );
      expect(repo.saves, 1);
      expect(repo.savedZoneElder, secondPeer.id);
    },
  );

  test(
    'zone save rejects a selection whose link is no longer available',
    () async {
      care.bindAccount(caregiver);
      care.selectedElderId = peer.id;
      await expectLater(
        care.saveZone(
          const CareZone(
            elderId: 'elder',
            name: 'Home',
            latitude: 30,
            longitude: 31,
            radiusMeters: 100,
          ),
        ),
        throwsStateError,
      );
      expect(repo.saves, 0);
    },
  );

  test(
    'elder zone save requires its explicit account and preserves the target',
    () async {
      care.bindAccount(elder);
      await expectLater(
        care.saveZone(
          const CareZone(
            name: 'Missing owner',
            latitude: 30,
            longitude: 31,
            radiusMeters: 100,
          ),
        ),
        throwsStateError,
      );
      await care.saveZone(
        const CareZone(
          elderId: 'elder',
          name: 'Home',
          latitude: 30,
          longitude: 31,
          radiusMeters: 100,
        ),
      );
      expect(repo.saves, 1);
      expect(repo.savedZoneElder, elder.id);
    },
  );

  test(
    'new account cannot receive a previous accounts delayed response',
    () async {
      final old = Completer<CareSnapshot>();
      repo.onLoad = (self, _) =>
          self == 'elder' ? old.future : Future.value(const CareSnapshot());
      care.bindAccount(elder);
      final pending = care.refresh();
      care.bindAccount(caregiver);
      await care.refresh();
      old.complete(
        const CareSnapshot(
          contacts: [CareContact(name: 'Private', phone: '123')],
        ),
      );
      await pending;
      expect(care.selfId, 'caregiver');
      expect(care.snapshot.contacts, isEmpty);
    },
  );

  test(
    'late own profile write does not rename a newly selected account',
    () async {
      final saved = Completer<void>();
      final repository = ProfileRepository(saved.future);
      final controller = CareController(repository)..bindAccount(elder);
      final operation = controller.saveOwnProfile('Edited Elder', '123');
      controller.bindAccount(caregiver);
      saved.complete();
      await operation;
      expect(controller.profile?.fullName, 'Caregiver');
      controller.dispose();
    },
  );

  test('signing out and back in cannot attach an old profile write', () async {
    final saved = Completer<void>();
    final controller = CareController(ProfileRepository(saved.future))
      ..bindAccount(elder);
    final operation = controller.saveOwnProfile('Old request', '123');
    controller.bindAccount(null);
    controller.bindAccount(elder);
    saved.complete();
    await operation;
    expect(controller.profile?.fullName, 'Elder');
    controller.dispose();
  });

  test(
    'failed profile save propagates without changing the saved name',
    () async {
      final saved = Completer<void>();
      final controller = CareController(ProfileRepository(saved.future))
        ..bindAccount(elder);
      final operation = controller.saveOwnProfile('Failed edit', '123');
      final assertion = expectLater(operation, throwsStateError);
      saved.completeError(StateError('write failed'));
      await assertion;
      expect(controller.profile?.fullName, 'Elder');
      expect(controller.loading, isFalse);
      controller.dispose();
    },
  );

  test(
    'failed medical write propagates and does not refresh away the form',
    () async {
      care.bindAccount(elder);
      var loads = 0;
      repo.onLoad = (_, _) async {
        loads++;
        return const CareSnapshot();
      };
      repo.writeError = StateError('rejected');
      await expectLater(
        care.saveContact(const CareContact(name: 'Name', phone: '123')),
        throwsStateError,
      );
      expect(loads, 0);
      expect(care.loading, isFalse);
    },
  );

  test(
    'selected elder load failure removes private data and can be retried',
    () async {
      repo.onLoad = (_, _) async => const CareSnapshot(peers: [peer]);
      care.bindAccount(caregiver);
      await care.refresh();
      repo.onLoad = (_, _) async => throw StateError('access removed');
      await care.selectElder(peer.id);
      expect(care.snapshot.contacts, isEmpty);
      expect(care.selectedElderId, isNull);
      expect(care.error, isNotNull);
      expect(care.loading, isFalse);
      repo.onLoad = (_, _) async => const CareSnapshot(peers: [peer]);
      await care.refresh();
      expect(care.selectedElderId, peer.id);
      expect(care.error, isNull);
    },
  );
  test(
    'revoked peer payload cannot retain medical rows without selection',
    () async {
      repo.onLoad = (_, _) async => const CareSnapshot(
        contacts: [CareContact(name: 'Private', phone: '123')],
      );
      care.bindAccount(caregiver);
      await care.refresh();
      expect(care.selectedElderId, isNull);
      expect(care.snapshot.contacts, isEmpty);
    },
  );

  test(
    'revocation during selected peer reload clears stale medical payload',
    () async {
      repo.onLoad = (_, target) async => target == null
          ? const CareSnapshot(peers: [peer])
          : const CareSnapshot(
              contacts: [CareContact(name: 'Private', phone: '123')],
            );
      care.bindAccount(caregiver);
      await care.refresh();
      expect(care.selectedElderId, isNull);
      expect(care.selectedPerson, isNull);
      expect(care.snapshot.contacts, isEmpty);
    },
  );
}

class ProfileRepository extends Repository {
  final Future<void> saved;
  ProfileRepository(this.saved);
  @override
  Future<void> saveOwnProfile(String name, String phone) => saved;
}
