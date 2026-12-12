import 'dart:async';

import 'package:eldercare/core/auth/account_backend.dart';
import 'package:eldercare/core/auth/auth_controller.dart';
import 'package:eldercare/core/auth/auth_scope.dart';
import 'package:eldercare/core/care/care_controller.dart';
import 'package:eldercare/core/care/care_models.dart';
import 'package:eldercare/core/care/care_repository.dart';
import 'package:eldercare/core/care/care_scope.dart';
import 'package:eldercare/core/l10n/translations.dart';
import 'package:eldercare/core/models/enums.dart';
import 'package:eldercare/features/caregiver/screens/caregiver_home_screen.dart';
import 'package:eldercare/features/caregiver/widgets/care_data_widgets.dart';
import 'package:eldercare/features/caregiver/screens/health_screen.dart';
import 'package:eldercare/features/caregiver/screens/link_elder_screen.dart';
import 'package:eldercare/features/caregiver/screens/safe_zone_screen.dart';
import 'package:eldercare/features/caregiver/screens/alerts_screen.dart';
import 'package:eldercare/features/caregiver/screens/confirm_link_screen.dart';
import 'package:eldercare/features/caregiver/screens/elder_linked_screen.dart';
import 'package:eldercare/features/caregiver/screens/caregiver_elder_profile_screen.dart';
import 'package:eldercare/features/caregiver/screens/caregiver_profile_screen.dart';
import 'package:eldercare/core/router/routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _Repository implements CareRepository {
  Future<CarePerson> Function(String)? preview;
  CareSnapshot saved = const CareSnapshot();
  int redeemCalls = 0;
  String? redeemedCode;
  int previewCalls = 0;
  int loadCalls = 0;
  String? previewedCode;
  Future<void> Function()? onRedeem;
  Future<void> Function()? onResolve;
  Future<void> Function(String, String)? onSaveProfile;
  @override
  Future<void> saveOwnProfile(String name, String phone) async {
    await onSaveProfile?.call(name, phone);
  }

  @override
  Future<CareSnapshot> load(String selfId, String? elderId) async {
    loadCalls++;
    return saved;
  }

  @override
  Future<CarePerson> previewLink(String code) async {
    previewCalls++;
    previewedCode = code;
    return preview!(code);
  }

  @override
  Future<void> redeemLink(String code, String relationship) async {
    redeemCalls++;
    redeemedCode = code;
    if (onRedeem != null) await onRedeem!();
  }

  @override
  Future<void> resolveAlert(String id) async {
    if (onResolve != null) await onResolve!();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AccountBackend implements AccountBackend {
  AccountProfile profile = const AccountProfile(
    id: 'caregiver',
    email: 'family@example.com',
    fullName: 'Family User',
    role: UserRole.caregiver,
  );
  @override
  AccountIdentity get currentIdentity => const AccountIdentity(
    id: 'caregiver',
    email: 'family@example.com',
    fullName: 'Family User',
  );
  @override
  Stream<AccountIdentity?> get identityChanges => const Stream.empty();
  @override
  Future<AccountProfile> loadProfile(AccountIdentity _) async => profile;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<CareController> _mount(
  WidgetTester tester,
  Widget screen, {
  CareSnapshot snapshot = const CareSnapshot(),
  _Repository? repository,
  AuthController? auth,
}) async {
  final oldLocale = AppLocale.notifier.value;
  AppLocale.set('en');
  final care = CareController(repository ?? _Repository())
    ..bindAccount(
      const AccountProfile(
        id: 'caregiver',
        email: 'family@example.com',
        fullName: 'Family User',
        role: UserRole.caregiver,
      ),
    )
    ..snapshot = snapshot;
  if (snapshot.peers.isNotEmpty) care.selectedElderId = snapshot.peers.first.id;
  Widget application = CareScope(
    controller: care,
    child: MaterialApp(home: Scaffold(body: screen)),
  );
  if (auth != null) {
    application = AuthScope(controller: auth, child: application);
  }
  await tester.pumpWidget(application);
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    care.dispose();
    AppLocale.notifier.value = oldLocale;
  });
  return care;
}

void main() {
  testWidgets('short caregiver pages can be pulled to refresh', (tester) async {
    final repository = _Repository();
    await _mount(
      tester,
      const CareDataPage(
        title: 'Short page',
        requireElder: false,
        child: Text('Short content'),
      ),
      repository: repository,
    );

    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, 360),
    );
    await tester.pumpAndSettle();

    expect(repository.loadCalls, 1);
  });

  testWidgets(
    'profile editor retains failed input and refreshes auth after a successful retry',
    (tester) async {
      final backend = _AccountBackend();
      final auth = AuthController(backend);
      await tester.runAsync(auth.initialize);
      var fail = true;
      final repository = _Repository()
        ..onSaveProfile = (name, phone) async {
          if (fail) throw StateError('private SQL detail');
          backend.profile = AccountProfile(
            id: 'caregiver',
            email: 'family@example.com',
            fullName: name,
            role: UserRole.caregiver,
          );
        };
      await _mount(
        tester,
        const CaregiverProfileScreen(),
        repository: repository,
        auth: auth,
      );
      addTearDown(auth.dispose);
      await tester.tap(find.widgetWithText(TextButton, 'Edit my details'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        'Updated Family Name',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Updated Family Name'), findsOneWidget);
      expect(
        find.text('Could not save your details. Try again.'),
        findsOneWidget,
      );
      fail = false;
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(auth.profile?.fullName, 'Updated Family Name');
      expect(find.text('Updated Family Name'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'reviewed elder is linked only after server redemption succeeds',
    (tester) async {
      AppLocale.set('en');
      const elder = CarePerson(
        id: 'actual-elder',
        fullName: 'Verified Elder',
        role: UserRole.elder,
        linkId: 'real-link',
      );
      final pending = Completer<void>();
      final repository = _Repository()
        ..preview = (_) async {
          return elder;
        }
        ..onRedeem = () async {
          await pending.future;
        };
      final care = CareController(repository)
        ..bindAccount(
          const AccountProfile(
            id: 'family',
            email: 'family@example.com',
            fullName: 'Family',
            role: UserRole.caregiver,
          ),
        );
      final router = GoRouter(
        initialLocation: Routes.caregiverLinkElder,
        routes: [
          GoRoute(
            path: Routes.caregiverLinkElder,
            builder: (_, _) => const LinkElderScreen(),
          ),
          GoRoute(
            path: Routes.caregiverConfirmLink,
            builder: (_, _) => const ConfirmLinkScreen(),
          ),
          GoRoute(
            path: Routes.caregiverLinked,
            builder: (_, _) => const ElderLinkedScreen(),
          ),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        care.dispose();
        AppLocale.set('ar');
      });
      await tester.pumpWidget(
        CareScope(
          controller: care,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'a1b2c3d4e5f607890a');
      await tester.tap(find.widgetWithText(FilledButton, 'Review elder'));
      await tester.pumpAndSettle();
      expect(find.text('Verified Elder'), findsOneWidget);
      expect(repository.redeemCalls, 0);
      expect(care.snapshot.peers, isEmpty);
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm link'));
      await tester.pump();
      expect(find.byType(ConfirmLinkScreen), findsOneWidget);
      expect(find.text('Account linked'), findsNothing);
      repository.saved = const CareSnapshot(peers: [elder]);
      pending.complete();
      await tester.pumpAndSettle();
      expect(find.text('Account linked'), findsOneWidget);
      expect(repository.previewedCode, 'A1B2C3D4E5F607890A');
      expect(repository.redeemedCode, 'A1B2C3D4E5F607890A');
      expect(care.snapshot.peers.single.id, 'actual-elder');
    },
  );

  testWidgets(
    'failed alert acknowledgement preserves the actual active alert',
    (tester) async {
      final repository = _Repository()
        ..onResolve = () async => throw StateError('private SQL detail');
      final snapshot = CareSnapshot(
        peers: const [
          CarePerson(id: 'elder', fullName: 'Elder', role: UserRole.elder),
        ],
        alerts: [
          CareAlert(
            id: 'alert',
            elderId: 'elder',
            kind: CareAlertKind.sos,
            message: 'Please help',
            createdAt: DateTime(2026, 12, 11),
          ),
        ],
      );
      final care = await _mount(
        tester,
        const AlertsScreen(),
        snapshot: snapshot,
        repository: repository,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Acknowledge'));
      await tester.pumpAndSettle();
      expect(find.text('Please help'), findsOneWidget);
      expect(care.snapshot.alerts.single.resolved, isFalse);
      expect(find.textContaining('private SQL detail'), findsNothing);
      expect(
        find.text(
          'Could not save this change. Check your connection and try again.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('new caregiver home shows no linked elder or invented status', (
    tester,
  ) async {
    await _mount(tester, const CaregiverHomeScreen());
    expect(find.text('No linked elders yet'), findsOneWidget);
    expect(find.text('محمد المنصور'), findsNothing);
    expect(find.textContaining('10:45'), findsNothing);
    expect(find.textContaining('98%'), findsNothing);
  });

  testWidgets('health shows only selected elder recorded values', (
    tester,
  ) async {
    await _mount(
      tester,
      const HealthScreen(),
      snapshot: CareSnapshot(
        peers: const [
          CarePerson(
            id: 'elder',
            fullName: 'Actual Elder',
            role: UserRole.elder,
          ),
        ],
        readings: [
          CareReading(
            type: CareReadingType.heartRate,
            value: 81,
            unit: 'bpm',
            measuredAt: DateTime(2026, 12, 11, 10, 30),
          ),
        ],
      ),
    );
    expect(find.text('Actual Elder'), findsOneWidget);
    expect(find.text('81 bpm'), findsOneWidget);
    expect(find.textContaining('98%'), findsNothing);
    expect(find.textContaining('3,420'), findsNothing);
  });

  testWidgets('missing location never reports inside or outside a zone', (
    tester,
  ) async {
    await _mount(
      tester,
      const SafeZoneScreen(),
      snapshot: const CareSnapshot(
        peers: [
          CarePerson(
            id: 'elder',
            fullName: 'Actual Elder',
            role: UserRole.elder,
          ),
        ],
        zones: [
          CareZone(
            id: 'zone',
            name: 'Home',
            latitude: 30,
            longitude: 31,
            radiusMeters: 100,
          ),
        ],
      ),
    );
    expect(find.text('No shared location yet'), findsOneWidget);
    expect(find.text('Inside zone'), findsNothing);
    expect(find.text('Outside zone'), findsNothing);
    expect(find.textContaining('Simulate'), findsNothing);
  });

  testWidgets(
    'link preview rejection stays on code entry and displays a safe error',
    (tester) async {
      final pending = Completer<CarePerson>();
      final repository = _Repository()..preview = (_) => pending.future;
      await _mount(tester, const LinkElderScreen(), repository: repository);
      await tester.enterText(find.byType(TextField), 'A1B2C3D4E5F607890A');
      await tester.tap(find.widgetWithText(FilledButton, 'Review elder'));
      await tester.pump();
      expect(find.byType(LinkElderScreen), findsOneWidget);
      pending.completeError(StateError('raw database detail'));
      await tester.pumpAndSettle();
      expect(
        find.text('Could not verify this code. Check it and try again.'),
        findsOneWidget,
      );
      expect(find.textContaining('raw database detail'), findsNothing);
      expect(find.byType(LinkElderScreen), findsOneWidget);
    },
  );

  testWidgets('invalid short link code is rejected before a server request', (
    tester,
  ) async {
    final repository = _Repository();
    await _mount(tester, const LinkElderScreen(), repository: repository);
    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'Review elder'));
    await tester.pumpAndSettle();
    expect(repository.previewCalls, 0);
    expect(find.text('Enter the 18-character code (0–9, A–F)'), findsOneWidget);
  });

  testWidgets('dose history preserves names of archived medications', (
    tester,
  ) async {
    await _mount(
      tester,
      const CaregiverElderProfileScreen(),
      snapshot: CareSnapshot(
        peers: const [
          CarePerson(id: 'elder', fullName: 'Elder', role: UserRole.elder),
        ],
        medications: const [
          CareMedication(
            id: 'archived-med',
            name: 'Previous prescription',
            dosage: 'One tablet',
            archived: true,
          ),
        ],
        doses: [
          CareDose(
            id: 'dose',
            scheduleId: 'schedule',
            medicationId: 'archived-med',
            day: DateTime(2026, 12, 10),
            status: CareDoseStatus.taken,
          ),
        ],
      ),
    );
    expect(find.text('Previous prescription'), findsOneWidget);
    expect(find.text('Archived medication'), findsNothing);
  });
}
