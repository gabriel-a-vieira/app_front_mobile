import 'package:dio/dio.dart';
import 'package:schedule_app_front/pages/report_page.dart';
import 'package:schedule_app_front/services/report_service.dart';
import 'package:schedule_app_front/widgets/report_revenue_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../support/test_app.dart';

class MockReportService extends Mock implements ReportService {}

class MockDio extends Mock implements Dio {}

Map<String, dynamic> reportJson() => {
  'revenue': {
    'realized': 1200.5,
    'expected': 300,
    'completedCount': 12,
    'openCount': 3,
    'awaitingOutcomeCount': 1,
    'averageTicket': 100.04,
    'previous': {
      'dateFrom': '2026-02-01',
      'dateTo': '2026-02-10',
      'realized': 1000,
    },
    'monthly': false,
    'series': [
      for (var day = 1; day <= 31; day++)
        {
          'date': '2026-03-${day.toString().padLeft(2, '0')}',
          'realized': day < 10 ? 130.0 : 0,
          'expected': day >= 9 ? 40.0 : 0,
        },
    ],
  },
  'professionals': [
    {
      'id': 'p1',
      'name': 'Carla Nogueira de Albuquerque Montenegro',
      'completedCount': 12,
      'realized': 1200.5,
      'averageTicket': 100.04,
      'noShowCount': 2,
    },
  ],
  'services': [
    {'id': 's1', 'name': 'Avaliação', 'quantity': 12, 'realized': 1200.5},
  ],
  'losses': {
    'noShowCount': 2,
    'noShowRate': 0.142,
    'noShowAmount': 150,
    'cancelledCount': 3,
    'cancellationRate': 0.15,
    'cancelledAmount': 200,
    'cancelledByClient': 2,
    'cancelledByCompany': 0,
    'cancelledByUnknown': 1,
    'clients': [
      {'id': 'c1', 'name': 'Beatriz', 'noShowCount': 2, 'amount': 150},
    ],
  },
};

void main() {
  const secureStorageChannel = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );

  late MockReportService service;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    service = MockReportService();
    when(
      () => service.overview(
        dateFrom: any(named: 'dateFrom'),
        dateTo: any(named: 'dateTo'),
        companyId: any(named: 'companyId'),
        professionalId: any(named: 'professionalId'),
      ),
    ).thenAnswer((_) async => ReportOverview.fromJson(reportJson()));

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, (call) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, null);
  });

  Future<void> pump(WidgetTester tester, String role) async {
    await tester.pumpWidget(
      testApp(ReportPage(currentUserRole: role, service: service)),
    );
    await tester.pump(const Duration(milliseconds: 200));
  }

  test('periods include their last day', () {
    final today = DateTime(2026, 1, 15);

    DateTimeRange range(ReportPeriod period) => period.range(today);

    expect(range(ReportPeriod.thisMonth).start, DateTime(2026, 1, 1));
    expect(range(ReportPeriod.thisMonth).end, DateTime(2026, 1, 31));
    expect(range(ReportPeriod.lastMonth).start, DateTime(2025, 12, 1));
    expect(range(ReportPeriod.lastMonth).end, DateTime(2025, 12, 31));
    expect(range(ReportPeriod.last30Days).start, DateTime(2025, 12, 17));
    expect(range(ReportPeriod.thisYear).end, DateTime(2026, 12, 31));
  });

  test('the axis uses round steps that cover the highest value', () {
    expect(chartScale(130), (max: 150.0, step: 50.0));
    expect(chartScale(400), (max: 400.0, step: 100.0));
    expect(chartScale(0).max, greaterThan(0));

    for (final value in [0.5, 7.0, 99.99, 1234.0, 98765.0]) {
      expect(chartScale(value).max, greaterThanOrEqualTo(value));
    }
  });

  test('sends ISO dates and only the filters in use', () async {
    final dio = MockDio();
    when(
      () => dio.get(any(), queryParameters: any(named: 'queryParameters')),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(),
        data: reportJson(),
      ),
    );

    final report = await ReportService(dio: dio, baseUrl: '/report').overview(
      dateFrom: DateTime(2026, 3),
      dateTo: DateTime(2026, 3, 31),
      companyId: 'c1',
    );

    expect(report.revenue.previous?.dateTo, DateTime(2026, 2, 10));
    verify(
      () => dio.get(
        '/report/overview',
        queryParameters: {
          'dateFrom': '2026-03-01',
          'dateTo': '2026-03-31',
          'companyId': 'c1',
        },
      ),
    ).called(1);
  });

  testWidgets('a company admin sees every section', (tester) async {
    await useDesktopTestSurface(tester);
    await pump(tester, 'COMPANY_ADMIN');

    expect(find.text('Todos os profissionais'), findsOneWidget);
    expect(find.text('Selecionar empresa'), findsNothing);
    expect(find.text('Desempenho por profissional'), findsOneWidget);
    expect(find.textContaining('20% a mais'), findsOneWidget);
    expect(find.textContaining('aguarda baixa'), findsOneWidget);
    expect(
      find.textContaining('2 pelo cliente, 1 sem registro'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Ver em tabela'));
    await tester.tap(find.text('Ver em tabela'));
    await tester.pump();
    expect(find.text('09/03'), findsOneWidget);
  });

  testWidgets('a professional gets no company or professional choice', (
    tester,
  ) async {
    await useDesktopTestSurface(tester);
    await pump(tester, 'PROFESSIONAL');

    expect(find.textContaining('Seus atendimentos'), findsOneWidget);
    expect(find.text('Todos os profissionais'), findsNothing);
    expect(find.text('Desempenho por profissional'), findsNothing);
    expect(find.text('Serviços mais vendidos'), findsOneWidget);
  });

  testWidgets('the master admin must pick a company first', (tester) async {
    await useDesktopTestSurface(tester);
    await pump(tester, 'MASTER_ADMIN');

    expect(find.textContaining('Selecione uma empresa'), findsOneWidget);
    verifyNever(
      () => service.overview(
        dateFrom: any(named: 'dateFrom'),
        dateTo: any(named: 'dateTo'),
      ),
    );
  });

  testWidgets('a filled report fits on a small phone', (tester) async {
    await usePhoneTestSurface(tester);
    await pump(tester, 'COMPANY_ADMIN');

    expect(find.text('Faltas e cancelamentos'), findsOneWidget);
  });
}
