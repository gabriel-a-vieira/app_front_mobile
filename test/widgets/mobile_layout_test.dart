import 'package:schedule_app_front/pages/appointment_management_page.dart';
import 'package:schedule_app_front/pages/availability_management_page.dart';
import 'package:schedule_app_front/pages/client_management_page.dart';
import 'package:schedule_app_front/pages/company_management_page.dart';
import 'package:schedule_app_front/pages/permission_management_page.dart';
import 'package:schedule_app_front/pages/product_management_page.dart';
import 'package:schedule_app_front/pages/professional_management_page.dart';
import 'package:schedule_app_front/pages/report_page.dart';
import 'package:schedule_app_front/pages/schedule_block_management_page.dart';
import 'package:schedule_app_front/pages/service_offering_management_page.dart';
import 'package:schedule_app_front/pages/user_management_page.dart';
import 'package:schedule_app_front/widgets/app_scaffold.dart';
import 'package:schedule_app_front/widgets/common/responsive_grid_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// Any widget that doesn't fit makes the test fail by itself (RenderFlex
/// overflow), so pumping a page at phone width is already the assertion.
void main() {
  const secureStorageChannel = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, (call) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, null);
  });

  const role = 'COMPANY_ADMIN';

  final pages = <String, Widget>{
    'agendamentos': const AppointmentManagementPage(currentUserRole: role),
    'disponibilidade': const AvailabilityManagementPage(currentUserRole: role),
    'clientes': const ClientManagementPage(currentUserRole: role),
    'empresas': const CompanyManagementPage(),
    'permissoes': const PermissionManagementPage(),
    'produtos': const ProductManagementPage(currentUserRole: role),
    'profissionais': const ProfessionalManagementPage(currentUserRole: role),
    'bloqueios': const ScheduleBlockManagementPage(currentUserRole: role),
    'relatorios': const ReportPage(currentUserRole: role),
    'servicos': const ServiceOfferingManagementPage(currentUserRole: role),
    'usuarios': const UserManagementPage(currentUserRole: role),
  };

  for (final page in pages.entries) {
    testWidgets('${page.key} fits on a small phone', (tester) async {
      await usePhoneTestSurface(tester);
      await tester.pumpWidget(testApp(page.value));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byIcon(Icons.menu), findsOneWidget);
    });
  }

  testWidgets('phone header moves the navigation into the menu', (
    tester,
  ) async {
    await usePhoneTestSurface(tester);
    await tester.pumpWidget(
      testApp(const AppScaffold(body: Text('conteudo da tela'))),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Meus Agendamentos'), findsNothing);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Meus Agendamentos'), findsOneWidget);
    expect(find.text('Tema claro/escuro'), findsOneWidget);
    // Logged-out visitors don't get the management modules.
    expect(find.text('ADMIN'), findsNothing);
  });

  testWidgets('desktop header keeps the navigation visible, without menu', (
    tester,
  ) async {
    await useDesktopTestSurface(tester);
    await tester.pumpWidget(testApp(const AppScaffold(body: SizedBox())));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Meus Agendamentos'), findsOneWidget);
    expect(find.byIcon(Icons.menu), findsNothing);
  });

  group('ResponsiveGridRow', () {
    final row = Scaffold(
      body: ResponsiveGridRow(
        labels: const ['Nome', 'Telefone'],
        cells: const [
          Expanded(flex: 3, child: Text('Maria')),
          Expanded(flex: 2, child: Text('1199999')),
        ],
      ),
    );

    testWidgets('is a labelled card on phones', (tester) async {
      await usePhoneTestSurface(tester);
      await tester.pumpWidget(testApp(row));

      expect(find.text('Telefone'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('1199999')).dy,
        greaterThan(tester.getTopLeft(find.text('Maria')).dy),
      );
    });

    testWidgets('is a plain table row on desktop', (tester) async {
      await useDesktopTestSurface(tester);
      await tester.pumpWidget(testApp(row));

      expect(find.text('Telefone'), findsNothing);
      expect(
        tester.getTopLeft(find.text('1199999')).dy,
        tester.getTopLeft(find.text('Maria')).dy,
      );
    });
  });
}
