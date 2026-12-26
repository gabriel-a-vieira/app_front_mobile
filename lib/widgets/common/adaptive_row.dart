import 'package:schedule_app_front/utils/responsive.dart';
import 'package:flutter/material.dart';

/// A [Row] that stacks its children on phones: page title + action buttons,
/// search field + filter chip and so on. [Expanded] children only make sense
/// side by side, so they are unwrapped when stacked.
class AdaptiveRow extends StatelessWidget {
  final List<Widget> children;
  final double spacing;
  final CrossAxisAlignment crossAxisAlignment;

  const AdaptiveRow({
    super.key,
    required this.children,
    this.spacing = 0,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  @override
  Widget build(BuildContext context) {
    if (!isCompactScreen(context)) {
      return Row(
        crossAxisAlignment: crossAxisAlignment,
        spacing: spacing,
        children: children,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        for (final child in children) child is Expanded ? child.child : child,
      ],
    );
  }
}
