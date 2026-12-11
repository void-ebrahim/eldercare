import 'dart:async';

import 'package:eldercare/core/auth/account_backend.dart';
import 'package:eldercare/core/care/care_controller.dart';
import 'package:eldercare/core/care/care_models.dart';
import 'package:eldercare/core/care/care_repository.dart';
import 'package:eldercare/core/care/care_scope.dart';
import 'package:eldercare/core/l10n/translations.dart';
import 'package:eldercare/core/models/enums.dart';
import 'package:eldercare/features/elder/elder_data.dart';
import 'package:eldercare/features/elder/screens/link_code_screen.dart';
import 'package:eldercare/features/elder/screens/medication_edit_screen.dart';
import 'package:eldercare/features/elder/screens/my_medications_screen.dart';
import 'package:eldercare/features/elder/screens/sos_countdown_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repository implements CareRepository {
  CareSnapshot saved = const CareSnapshot();
  Future<void> Function(String, DateTime, CareDoseStatus)? onRecord;
  Future<void> Function(CareMedication)? onMedication;
  Future<LinkCode> Function()? onCode;
  Future<void> Function(String, CareLocation?)? onSos;
  CareMedication? submitted;
  int recordCalls = 0;
  int medicationCalls = 0;
  int codeCalls = 0;
  int sosCalls = 0;
  @override
  Future<CareSnapshot> load(String selfId, String? elderId) async => saved;
  @override
  Future<void> recordDose(
    String id,
    DateTime day,
    CareDoseStatus status,
  ) async {
    recordCalls++;
    await onRecord?.call(id, day, status);
  }

  @override
  Future<void> saveMedication(String elderId, CareMedication medication) async {
    medicationCalls++;
    submitted = medication;
    await onMedication?.call(medication);
  }

  @override
  Future<LinkCode> issueLinkCode() async {
    codeCalls++;
    return onCode!();
  }

  @override
  Future<void> sendSos(String message, CareLocation? location) async {
    sosCalls++;
    await onSos?.call(message, location);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<CareController> _mount(
  WidgetTester tester,
  Widget screen,
  _Repository repository,
) async {
  AppLocale.set('en');
  final controller = CareController(repository)
    ..bindAccount(
      const AccountProfile(
        id: 'elder',
        email: 'elder@example.com',
        fullName: 'Real Account',
        role: UserRole.elder,
      ),
    )
    ..snapshot = repository.saved;
  await tester.pumpWidget(
    CareScope(
      controller: controller,
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    AppLocale.set('ar');
  });
  return controller;
}

void main() {
  testWidgets('new account has zero doses and no prototype medication', (
    tester,
  ) async {
    await _mount(tester, const MyMedicationsScreen(), _Repository());
    expect(find.text('Today: 0 of 0 doses taken'), findsOneWidget);
    expect(find.text('No doses are scheduled for today.'), findsOneWidget);
    expect(find.textContaining('Amlodipine'), findsNothing);
    expect(find.textContaining('Mohammed'), findsNothing);
  });

  testWidgets('taken status changes only after the dose write succeeds', (
    tester,
  ) async {
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    final repository = _Repository();
    const medication = CareMedication(
      id: 'med',
      name: 'Actual medicine',
      dosage: 'Prescribed dose',
      schedules: [CareSchedule(id: 'schedule', time: '08:00')],
    );
    repository.saved = CareSnapshot(
      medications: const [medication],
      doses: [
        CareDose(
          id: 'yesterday',
          scheduleId: 'schedule',
          medicationId: 'med',
          day: day.subtract(const Duration(days: 1)),
          status: CareDoseStatus.taken,
        ),
      ],
    );
    final pending = Completer<void>();
    repository.onRecord = (id, recordedDay, status) async {
      expect(id, 'schedule');
      expect(sameCareDay(recordedDay, day), isTrue);
      await pending.future;
      repository.saved = CareSnapshot(
        medications: const [medication],
        doses: [
          CareDose(
            id: 'today',
            scheduleId: id,
            medicationId: 'med',
            day: recordedDay,
            status: status,
          ),
        ],
      );
    };
    await _mount(tester, const MyMedicationsScreen(), repository);
    expect(find.text('Today: 0 of 1 doses taken'), findsOneWidget);
    await tester.ensureVisible(find.text('Taken'));
    await tester.tap(find.text('Taken'));
    await tester.pump();
    expect(repository.recordCalls, 1);
    expect(find.text('Today: 0 of 1 doses taken'), findsOneWidget);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('Today: 1 of 1 doses taken'), findsOneWidget);
  });

  test('daily medication list excludes other weekdays and treatment dates', () {
    final day = DateTime(2026, 12, 11);
    final snapshot = CareSnapshot(
      medications: [
        CareMedication(
          id: 'future',
          name: 'Future',
          dosage: 'x',
          startDate: DateTime(2026, 12, 12),
          schedules: const [CareSchedule(id: 'f', time: '08:00')],
        ),
        CareMedication(
          id: 'ended',
          name: 'Ended',
          dosage: 'x',
          endDate: DateTime(2026, 12, 10),
          schedules: const [CareSchedule(id: 'e', time: '08:00')],
        ),
        const CareMedication(
          id: 'other-day',
          name: 'Other day',
          dosage: 'x',
          schedules: [
            CareSchedule(id: 'o', time: '08:00', weekdays: [1]),
          ],
        ),
        const CareMedication(
          id: 'active',
          name: 'Active',
          dosage: 'x',
          schedules: [
            CareSchedule(id: 'a', time: '08:00', weekdays: [5]),
          ],
        ),
      ],
    );
    expect(elderDosesForDay(snapshot, day).map((e) => e.medication.id), [
      'active',
    ]);
  });

  testWidgets(
    'failed medication edit stays visible and preserves schedule identity',
    (tester) async {
      final repository = _Repository()
        ..onMedication = (_) async => throw StateError('offline');
      await _mount(
        tester,
        const MedicationEditScreen(
          initial: CareMedication(
            id: 'med',
            name: 'Actual medicine',
            dosage: 'One tablet',
            schedules: [CareSchedule(id: 'original-schedule', time: '08:00')],
          ),
        ),
        repository,
      );
      await tester.enterText(
        find.byType(TextFormField).first,
        'Edited medicine',
      );
      tester.testTextInput.hide();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final saveButton = find.widgetWithText(ElevatedButton, 'Save');
      await tester.scrollUntilVisible(
        saveButton,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(
        tester.element(saveButton),
        alignment: 1.0,
        duration: Duration.zero,
      );
      await tester.pumpAndSettle();
      expect(saveButton.hitTestable(), findsOneWidget);
      await tester.tap(saveButton.hitTestable());
      await tester.pumpAndSettle();
      expect(repository.submitted?.id, 'med');
      expect(repository.submitted?.schedules.single.id, 'original-schedule');
      expect(repository.submitted?.name, 'Edited medicine');
      expect(
        find.text('Could not save medication. Please try again.'),
        findsOneWidget,
      );
      expect(find.byType(MedicationEditScreen), findsOneWidget);
    },
  );

  testWidgets('link code is issued by the server only after explicit request', (
    tester,
  ) async {
    final pending = Completer<LinkCode>();
    final repository = _Repository()..onCode = () => pending.future;
    await _mount(tester, const LinkCodeScreen(), repository);
    expect(repository.codeCalls, 0);
    expect(find.byType(SelectableText), findsNothing);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create a new code'));
    await tester.pump();
    expect(repository.codeCalls, 1);
    expect(find.byType(SelectableText), findsNothing);
    pending.complete(
      LinkCode(
        code: 'ABCDEF0123456789AB',
        expiresAt: DateTime.now().add(const Duration(minutes: 4)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ABCDEF0123456789AB'), findsOneWidget);
  });

  testWidgets(
    'SOS waits for countdown and never claims delivery after a failed write',
    (tester) async {
      final repository = _Repository()
        ..onSos = (_, location) async {
          expect(location, isNull);
          throw StateError('offline');
        };
      await _mount(tester, const SosCountdownScreen(), repository);
      expect(repository.sosCalls, 0);
      await tester.pump(const Duration(seconds: 2));
      expect(repository.sosCalls, 0);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(repository.sosCalls, 1);
      expect(find.text('Help request saved'), findsNothing);
      expect(find.textContaining('The request was not saved.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    },
  );
}
