import 'package:flutter/widgets.dart';

/// Below this width (phones, upright tablets split in half) tables become
/// stacked cards and side-by-side blocks go one under the other.
const double compactScreenWidth = 760;

/// Below this width the top navigation doesn't fit next to the logo and
/// moves into the menu button.
const double compactHeaderWidth = 900;

bool isCompactScreen(BuildContext context) =>
    MediaQuery.sizeOf(context).width < compactScreenWidth;

bool isCompactHeader(BuildContext context) =>
    MediaQuery.sizeOf(context).width < compactHeaderWidth;
