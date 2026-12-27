import 'dart:math';

import 'package:schedule_app_front/services/report_service.dart';
import 'package:schedule_app_front/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

final _money = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');

/// Top of the value axis and the distance between its ticks: the smallest
/// round step (1, 2 or 5 times a power of ten) that covers [maxValue] in at
/// most four intervals.
({double max, double step}) chartScale(double maxValue) {
  if (maxValue <= 0) return (max: 100, step: 25);

  final raw = maxValue / 4;
  final power = pow(10, (log(raw) / ln10).floor()).toDouble();
  final step = [1, 2, 5, 10].map((n) => n * power).firstWhere((s) => s >= raw * 0.9999);

  return (max: (maxValue / step - 0.0001).ceil() * step, step: step);
}

/// Realized and expected revenue stacked per day or month. Hovering or
/// touching a column shows its values in the line above the plot; the same
/// numbers are available as a table.
class ReportRevenueChart extends StatefulWidget {
  final List<RevenuePoint> series;
  final bool monthly;

  const ReportRevenueChart({
    super.key,
    required this.series,
    required this.monthly,
  });

  @override
  State<ReportRevenueChart> createState() => _ReportRevenueChartState();
}

class _ReportRevenueChartState extends State<ReportRevenueChart> {
  static const _axisWidth = 58.0;

  int? _active;
  bool _asTable = false;

  @override
  void didUpdateWidget(ReportRevenueChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.series != widget.series) _active = null;
  }

  String _label(DateTime date) =>
      DateFormat(widget.monthly ? 'MM/yyyy' : 'dd/MM').format(date);

  void _select(Offset position, double width) {
    final slot = (width - _axisWidth) / widget.series.length;
    final index = ((position.dx - _axisWidth) / slot).floor();
    final active = index < 0 || index >= widget.series.length ? null : index;

    if (active != _active) setState(() => _active = active);
  }

  Widget _legend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 13)),
      ],
    );
  }

  Widget _plot(ColorScheme colors) {
    final active = _active == null ? null : widget.series[_active!];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 40,
          child: Text(
            active == null
                ? 'Passe o mouse ou toque em uma coluna para ver os valores'
                : '${_label(active.date)}: ${_money.format(active.realized)} '
                      'realizado, ${_money.format(active.expected)} previsto',
            style: TextStyle(
              fontSize: 13,
              fontWeight: active == null ? FontWeight.w400 : FontWeight.w700,
              color: active == null ? colors.onSurfaceVariant : colors.onSurface,
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;

            return MouseRegion(
              onHover: (event) => _select(event.localPosition, width),
              onExit: (_) => setState(() => _active = null),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) => _select(details.localPosition, width),
                onHorizontalDragUpdate: (details) =>
                    _select(details.localPosition, width),
                child: Semantics(
                  label: 'Gráfico de faturamento. Use "Ver em tabela" para ler os valores.',
                  child: CustomPaint(
                    size: Size(width, 220),
                    painter: _RevenuePainter(
                      series: widget.series,
                      labels: [for (final p in widget.series) _label(p.date)],
                      active: _active,
                      axisWidth: _axisWidth,
                      realized: colors.chartRealized,
                      expected: colors.chartExpected,
                      grid: colors.outlineVariant,
                      text: colors.onSurfaceVariant,
                      highlight: colors.onSurface.withValues(alpha: 0.06),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _table(ColorScheme colors) {
    final rows = widget.series.where((point) => point.total > 0).toList();

    if (rows.isEmpty) return const Text('Nenhum valor no período');

    Widget line(String date, String realized, String expected, {bool header = false}) {
      final style = TextStyle(
        fontSize: 13,
        fontWeight: header ? FontWeight.w700 : FontWeight.w400,
      );

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(flex: 2, child: Text(date, style: style)),
            Expanded(flex: 3, child: Text(realized, style: style, textAlign: TextAlign.end)),
            Expanded(flex: 3, child: Text(expected, style: style, textAlign: TextAlign.end)),
          ],
        ),
      );
    }

    return Column(
      children: [
        line(widget.monthly ? 'Mês' : 'Dia', 'Realizado', 'Previsto', header: true),
        Divider(height: 1, color: colors.outlineVariant),
        for (final point in rows)
          line(
            _label(point.date),
            _money.format(point.realized),
            _money.format(point.expected),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _legend(colors.chartRealized, 'Realizado'),
            _legend(colors.chartExpected, 'Previsto'),
            TextButton(
              onPressed: () => setState(() => _asTable = !_asTable),
              child: Text(_asTable ? 'Ver em gráfico' : 'Ver em tabela'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _asTable ? _table(colors) : _plot(colors),
      ],
    );
  }
}

class _RevenuePainter extends CustomPainter {
  static const _bottom = 24.0;
  static const _top = 8.0;

  final List<RevenuePoint> series;
  final List<String> labels;
  final int? active;
  final double axisWidth;
  final Color realized;
  final Color expected;
  final Color grid;
  final Color text;
  final Color highlight;

  _RevenuePainter({
    required this.series,
    required this.labels,
    required this.active,
    required this.axisWidth,
    required this.realized,
    required this.expected,
    required this.grid,
    required this.text,
    required this.highlight,
  });

  TextPainter _text(String value) => TextPainter(
    text: TextSpan(
      text: value,
      style: TextStyle(color: text, fontSize: 11),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    if (series.isEmpty) return;

    final scale = chartScale(series.map((p) => p.total).reduce(max));
    final baseline = size.height - _bottom;
    final plotHeight = baseline - _top;
    final axisFormat = scale.max >= 10000
        ? NumberFormat.compact(locale: 'pt_BR')
        : NumberFormat.decimalPattern('pt_BR');

    double heightOf(double value) => value / scale.max * plotHeight;

    for (var tick = 0; tick * scale.step <= scale.max * 1.0001; tick++) {
      final value = tick * scale.step;
      final y = baseline - heightOf(value);

      canvas.drawLine(
        Offset(axisWidth, y),
        Offset(size.width, y),
        Paint()
          ..color = grid
          ..strokeWidth = 1,
      );

      final label = _text(axisFormat.format(value));
      label.paint(
        canvas,
        Offset(axisWidth - 8 - label.width, y - label.height / 2),
      );
    }

    final slot = (size.width - axisWidth) / series.length;
    final barWidth = min(24.0, slot * 0.7);
    final widestLabel = labels.map((l) => _text(l).width).reduce(max);
    final labelEvery = max(1, ((widestLabel + 8) / slot).ceil());

    for (var i = 0; i < series.length; i++) {
      final center = axisWidth + slot * (i + 0.5);

      if (i == active) {
        canvas.drawRect(
          Rect.fromLTRB(center - slot / 2, _top, center + slot / 2, baseline),
          Paint()..color = highlight,
        );
      }

      var bottom = baseline;
      final segments = [
        (series[i].realized, realized),
        (series[i].expected, expected),
      ].where((segment) => segment.$1 > 0).toList();

      for (var s = 0; s < segments.length; s++) {
        final (value, color) = segments[s];
        final top = bottom - heightOf(value);
        final isEnd = s == segments.length - 1;
        // The gap between stacked segments comes out of the upper one
        final start = s == 0 ? bottom : bottom - 2;
        final radius = isEnd
            ? Radius.circular(min(4.0, barWidth / 2))
            : Radius.zero;

        if (start > top) {
          canvas.drawRRect(
            RRect.fromLTRBAndCorners(
              center - barWidth / 2,
              top,
              center + barWidth / 2,
              start,
              topLeft: radius,
              topRight: radius,
            ),
            Paint()..color = color,
          );
        }

        bottom = top;
      }

      if (i % labelEvery == 0) {
        final label = _text(labels[i]);
        final x = (center - label.width / 2).clamp(
          0.0,
          max<double>(0, size.width - label.width),
        );
        label.paint(canvas, Offset(x, baseline + 8));
      }
    }
  }

  @override
  bool shouldRepaint(_RevenuePainter old) =>
      old.series != series ||
      old.active != active ||
      old.realized != realized ||
      old.expected != expected ||
      old.grid != grid ||
      old.text != text;
}
