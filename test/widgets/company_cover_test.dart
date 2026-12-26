import 'package:app_front_mobile/widgets/common/company_cover.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('initials use the first and last words', () {
    expect(CompanyCover.initials('Studio Bela Vida'), 'SV');
    expect(CompanyCover.initials('  arena '), 'A');
    expect(CompanyCover.initials(''), '');
  });

  testWidgets('falls back to the initials when the photo fails to load', (
    tester,
  ) async {
    // Every network request fails with HTTP 400 in widget tests
    await tester.pumpWidget(
      const MaterialApp(
        home: CompanyCover(
          imageUrl: 'https://teste.com/foto.png',
          name: 'Studio Bela',
          height: 150,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SB'), findsOneWidget);
  });
}
