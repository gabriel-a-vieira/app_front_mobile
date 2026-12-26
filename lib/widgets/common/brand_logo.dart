import 'package:flutter/material.dart';

/// Softix logo with the symbol and the name, in the version that suits the
/// current theme.
class BrandLogo extends StatelessWidget {
  final double height;

  const BrandLogo({super.key, required this.height});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Image.asset(
      isDark
          ? 'assets/brand/logo_horizontal_dark.png'
          : 'assets/brand/logo_horizontal_light.png',
      height: height,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'Softix',
    );
  }
}

/// Only the "S" symbol, in the version for dark backgrounds (the auth modals
/// are dark in both themes).
class BrandSymbol extends StatelessWidget {
  final double height;

  const BrandSymbol({super.key, required this.height});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/brand/symbol_dark.png',
      height: height,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'Softix',
    );
  }
}
