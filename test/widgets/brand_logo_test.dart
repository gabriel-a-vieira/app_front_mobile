import 'package:schedule_app_front/widgets/common/brand_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (brightness, asset) in [
    (Brightness.light, 'assets/brand/logo_horizontal_light.png'),
    (Brightness.dark, 'assets/brand/logo_horizontal_dark.png'),
  ]) {
    testWidgets('BrandLogo follows the ${brightness.name} theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: const BrandLogo(height: 34),
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      expect((image.image as AssetImage).assetName, asset);
      expect(find.bySemanticsLabel('Softix'), findsOneWidget);
      // Fails when the file is missing from the pubspec
      expect(tester.takeException(), isNull);
    });
  }
}
