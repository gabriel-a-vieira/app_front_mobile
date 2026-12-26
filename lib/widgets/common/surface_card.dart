import 'package:flutter/material.dart';

/// White (graphite in dark mode) card with a soft shadow, that lifts a little
/// under the mouse when it can be tapped.
class SurfaceCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  @override
  State<SurfaceCard> createState() => _SurfaceCardState();
}

class _SurfaceCardState extends State<SurfaceCard> {
  static final _radius = BorderRadius.circular(14);

  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        borderRadius: _radius,
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: colorScheme.onSurface.withValues(
                alpha: _hovered ? 0.12 : 0.05,
              ),
              blurRadius: _hovered ? 20 : 10,
              offset: Offset(0, _hovered ? 6 : 2),
            ),
        ],
      ),
      child: Material(
        color: colorScheme.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: _radius,
          side: BorderSide(
            color: _hovered
                ? colorScheme.primary.withValues(alpha: 0.5)
                : colorScheme.outlineVariant,
          ),
        ),
        child: InkWell(
          onTap: widget.onTap,
          onHover: widget.onTap == null
              ? null
              : (hovered) => setState(() => _hovered = hovered),
          child: Padding(padding: widget.padding, child: widget.child),
        ),
      ),
    );
  }
}
