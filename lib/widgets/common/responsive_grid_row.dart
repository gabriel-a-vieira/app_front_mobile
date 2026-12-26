import 'package:schedule_app_front/utils/responsive.dart';
import 'package:flutter/material.dart';

/// One line of a management grid. On wide screens it is the usual table row;
/// on phones it becomes a card: the first cell as the title and each of the
/// others as "label: value", so nothing gets squeezed or cut.
///
/// [labels] must match [cells] one to one (same conditionals included).
class ResponsiveGridRow extends StatelessWidget {
  final Widget? leading;
  final List<String> labels;
  final List<Expanded> cells;

  ResponsiveGridRow({
    super.key,
    this.leading,
    required this.labels,
    required this.cells,
  }) : assert(labels.length == cells.length);

  /// Row height for the container around it: fixed on the table, free on the
  /// card.
  static double? height(BuildContext context, double tableHeight) =>
      isCompactScreen(context) ? null : tableHeight;

  @override
  Widget build(BuildContext context) {
    if (!isCompactScreen(context)) {
      return Row(children: [?leading, ...cells]);
    }

    final labelColor = Theme.of(
      context,
    ).colorScheme.onSurface.withValues(alpha: 0.65);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          ?leading,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                DefaultTextStyle.merge(
                  style: const TextStyle(fontWeight: FontWeight.w700),
                  child: cells.first.child,
                ),
                for (var i = 1; i < cells.length; i++)
                  Row(
                    children: [
                      SizedBox(
                        width: 92,
                        child: Text(
                          labels[i],
                          style: TextStyle(color: labelColor, fontSize: 12),
                        ),
                      ),
                      Expanded(child: cells[i].child),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Header of a management grid. Column titles have no use above cards, so on
/// phones only the "select all" checkbox remains.
class ResponsiveGridHeader extends StatelessWidget {
  final Widget selectAll;
  final List<Widget> cells;

  const ResponsiveGridHeader({
    super.key,
    required this.selectAll,
    required this.cells,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        selectAll,
        if (isCompactScreen(context))
          const Text(
            'Selecionar todos',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          )
        else
          ...cells,
      ],
    );
  }
}
