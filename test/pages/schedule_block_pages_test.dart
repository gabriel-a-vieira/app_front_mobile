import 'package:schedule_app_front/pages/schedule_block_form_page.dart';
import 'package:schedule_app_front/pages/schedule_block_management_page.dart';
import 'package:schedule_app_front/services/schedule_block_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../support/test_app.dart';

class MockScheduleBlockService extends Mock implements ScheduleBlockService {}

void main() {
  const secureStorageChannel = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );

  late MockScheduleBlockService service;

  setUpAll(() {
    registerFallbackValue(
      ScheduleBlockRequest(
        companyId: '',
        professionalId: '',
        startAt: DateTime(2026),
        endAt: DateTime(2027),
        reason: '',
      ),
    );
  });

  setUp(() {
    service = MockScheduleBlockService();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, (call) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, null);
  });

  ScheduleBlock block({
    String professionalId = '',
    String professionalName = '',
    required DateTime startAt,
    required DateTime endAt,
    int affectedAppointments = 0,
  }) {
    return ScheduleBlock(
      id: 'b1',
      companyId: 'c1',
      companyName: 'Estúdio Alfa',
      professionalId: professionalId,
      professionalName: professionalName,
      startAt: startAt,
      endAt: endAt,
      reason: 'Feriado',
      affectedAppointments: affectedAppointments,
    );
  }

  group('buildBlockPeriod', () {
    final day = DateTime(2026, 12, 31);

    test('all-day blocks end at 00:00 of the following day', () {
      final period = buildBlockPeriod(allDay: true, firstDay: day, lastDay: day);

      expect(period?.start, DateTime(2026, 12, 31));
      expect(period?.end, DateTime(2027, 1, 1));
    });

    test('ignores leftover times when all-day', () {
      final period = buildBlockPeriod(
        allDay: true,
        firstDay: day,
        lastDay: day,
        startTime: const TimeOfDay(hour: 14, minute: 0),
        endTime: const TimeOfDay(hour: 9, minute: 0),
      );

      expect(period?.start, DateTime(2026, 12, 31));
    });

    test('rejects a period that does not end after it starts', () {
      const time = TimeOfDay(hour: 14, minute: 0);

      expect(
        buildBlockPeriod(
          allDay: false,
          firstDay: day,
          lastDay: day,
          startTime: time,
          endTime: time,
        ),
        isNull,
      );
    });
  });

  test('blockPeriodLabel covers single days, ranges and hours', () {
    String label(DateTime start, DateTime end) =>
        blockPeriodLabel(block(startAt: start, endAt: end));

    expect(label(DateTime(2026, 12, 25), DateTime(2026, 12, 26)), '25/12/2026');
    expect(
      label(DateTime(2026, 12, 24), DateTime(2027, 1, 3)),
      '24/12/2026 a 02/01/2027',
    );
    expect(
      label(DateTime(2026, 12, 24, 14), DateTime(2026, 12, 24, 16)),
      '24/12/2026, 14:00 às 16:00',
    );
    expect(
      label(DateTime(2026, 12, 24, 14), DateTime(2026, 12, 26, 10)),
      '24/12/2026 14:00 a 26/12/2026 10:00',
    );
  });

  testWidgets('the list shows blocks and reloads including past ones', (
    tester,
  ) async {
    await useDesktopTestSurface(tester);

    when(
      () => service.findAll(
        page: any(named: 'page'),
        size: any(named: 'size'),
        search: any(named: 'search'),
        includePast: any(named: 'includePast'),
      ),
    ).thenAnswer(
      (_) async => ScheduleBlockPage(
        content: [
          block(startAt: DateTime(2026, 12, 25), endAt: DateTime(2026, 12, 26)),
        ],
        number: 0,
        last: true,
      ),
    );

    await tester.pumpWidget(
      testApp(
        ScheduleBlockManagementPage(
          currentUserRole: 'COMPANY_ADMIN',
          service: service,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Empresa inteira'), findsOneWidget);
    expect(find.text('25/12/2026'), findsOneWidget);
    expect(find.text('Empresa'), findsNothing);

    await tester.tap(find.text('Mostrar passados'));
    await tester.pumpAndSettle();

    verify(
      () => service.findAll(page: 0, size: 10, search: '', includePast: true),
    ).called(1);
  });

  testWidgets('an empty form shows the required-field errors', (tester) async {
    await useDesktopTestSurface(tester);

    await tester.pumpWidget(
      testApp(
        ScheduleBlockFormPage(
          currentUserRole: 'MASTER_ADMIN',
          service: service,
        ),
      ),
    );

    await tester.ensureVisible(find.text('Salvar bloqueio'));
    await tester.tap(find.text('Salvar bloqueio'));
    await tester.pump();

    expect(find.text('Empresa é obrigatória'), findsOneWidget);
    expect(find.text('Profissional é obrigatório'), findsOneWidget);
    expect(find.text('Data inicial é obrigatória'), findsOneWidget);
    verifyNever(
      () => service.save(
        id: any(named: 'id'),
        request: any(named: 'request'),
      ),
    );
  });

  testWidgets(
    'saving keeps the loaded period and warns about booked appointments',
    (tester) async {
      await useDesktopTestSurface(tester);

      final start = DateTime(2030, 12, 24);
      final end = DateTime(2030, 12, 26);

      when(() => service.findById('b1')).thenAnswer(
        (_) async => block(
          professionalId: 'p1',
          professionalName: 'Ana',
          startAt: start,
          endAt: end,
        ),
      );
      when(
        () => service.save(
          id: any(named: 'id'),
          request: any(named: 'request'),
        ),
      ).thenAnswer(
        (_) async =>
            block(startAt: start, endAt: end, affectedAppointments: 2),
      );

      await tester.pumpWidget(
        testApp(
          ScheduleBlockFormPage(
            currentUserRole: 'COMPANY_ADMIN',
            blockId: 'b1',
            service: service,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('25/12/2030'), findsOneWidget);

      // Switching to the whole company must drop the loaded professional.
      await tester.tap(find.text('Bloquear a empresa inteira'));
      await tester.pumpAndSettle();
      expect(find.text('Ana'), findsNothing);

      await tester.ensureVisible(find.text('Salvar bloqueio'));
      await tester.tap(find.text('Salvar bloqueio'));
      // Not pumpAndSettle: the button keeps spinning behind the dialog.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Há agendamentos nesse período'), findsOneWidget);
      expect(find.textContaining('2 agendamentos'), findsOneWidget);

      final request =
          verify(
                () => service.save(
                  id: 'b1',
                  request: captureAny(named: 'request'),
                ),
              ).captured.single
              as ScheduleBlockRequest;
      expect(request.professionalId, isEmpty);
      expect(request.startAt, start);
      expect(request.endAt, end);
    },
  );
}
