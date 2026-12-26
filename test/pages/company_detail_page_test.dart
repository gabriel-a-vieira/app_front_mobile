import 'package:app_front_mobile/pages/company_detail_page.dart';
import 'package:app_front_mobile/services/company_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

void main() {
  testWidgets('keeps the page usable when the company has no extra data', (
    tester,
  ) async {
    await useDesktopTestSurface(tester);

    await tester.pumpWidget(
      testApp(
        CompanyDetailPage(
          company: CompanySummary.fromJson({
            'id': 'c1',
            'tradeName': 'Studio Bela',
            'typeLabel': 'Estética',
          }),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Studio Bela'), findsOneWidget);
    expect(find.text('Estética'), findsOneWidget);
    expect(find.text('Agendar agora'), findsOneWidget);

    // Sections without data, and features that don't exist yet, stay hidden
    expect(find.text('Comodidades'), findsNothing);
    expect(find.text('Formas de pagamento'), findsNothing);
    expect(find.text('Redes sociais'), findsNothing);
    expect(find.text('Fidelidade'), findsNothing);
    expect(find.text('Avaliações'), findsOneWidget);
  });
}
