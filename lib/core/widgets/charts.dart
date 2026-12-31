import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/report.dart';
import '../l10n/strings.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';

/// A round axis top with four even steps at or above [max].
({double top, double step}) niceAxis(int max) {
  if (max <= 0) return (top: 400000, step: 100000);
  final raw = max / 4;
  final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  final step = [
    1,
    2,
    2.5,
    5,
    10,
  ].map((m) => m * mag).firstWhere((s) => s * 4 >= max * (1 - 1e-9));
  return (top: step * 4, step: step);
}

FlGridData _grid(AppPalette p, double step) => FlGridData(
  drawVerticalLine: false,
  horizontalInterval: step,
  getDrawingHorizontalLine: (_) =>
      FlLine(color: p.outline.withValues(alpha: 0.6), strokeWidth: 1),
);

FlTitlesData _titles(
  BuildContext context,
  double step,
  String Function(int) x,
  int count,
) {
  final style = context.texts.labelSmall!.copyWith(fontSize: 10.5);
  const off = AxisTitles(sideTitles: SideTitles(showTitles: false));
  return FlTitlesData(
    topTitles: off,
    rightTitles: off,
    leftTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 44,
        interval: step,
        getTitlesWidget: (v, meta) => SideTitleWidget(
          meta: meta,
          child: Text(
            context.f.compact(v),
            style: style,
            textScaler: TextScaler.noScaling,
          ),
        ),
      ),
    ),
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 28,
        interval: 1,
        getTitlesWidget: (v, meta) {
          final i = v.round();
          if ((v - i).abs() > 0.01 || i < 0 || i >= count) {
            return const SizedBox.shrink();
          }
          // Long ranges keep every nth label so they never collide.
          final every = (count / 12).ceil();
          if (i % every != 0) return const SizedBox.shrink();
          return SideTitleWidget(
            meta: meta,
            child: Text(x(i), style: style, textScaler: TextScaler.noScaling),
          );
        },
      ),
    ),
  );
}

TextStyle _tipStyle(BuildContext context) =>
    context.texts.labelMedium!.copyWith(color: context.colors.text);

/// Income solid, expense dashed: the two stay apart without colour.
class CashflowLineChart extends StatelessWidget {
  const CashflowLineChart(this.data, {super.key, this.height = 190});
  final List<BucketTotals> data;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.colors, f = context.f, s = context.s;
    final axis = niceAxis(
      data.fold(
        0,
        (m, b) => math.max(m, math.max(b.totals.income, b.totals.expense)),
      ),
    );
    LineChartBarData line(
      int Function(BucketTotals) of,
      Color color, {
      bool dashed = false,
    }) => LineChartBarData(
      spots: [
        for (final (i, b) in data.indexed)
          FlSpot(i.toDouble(), of(b).toDouble()),
      ],
      color: color,
      barWidth: 2.5,
      isCurved: true,
      curveSmoothness: 0.25,
      preventCurveOverShooting: true,
      isStrokeCapRound: true,
      dashArray: dashed ? const [7, 5] : null,
      dotData: FlDotData(
        checkToShowDot: (spot, _) => spot.x == data.length - 1,
        getDotPainter: (_, _, _, _) => FlDotCirclePainter(
          radius: 4.5,
          color: color,
          strokeWidth: 2,
          strokeColor: p.surface,
        ),
      ),
      belowBarData: BarAreaData(
        show: !dashed,
        color: color.withValues(alpha: 0.08),
      ),
    );
    return SizedBox(
      height: height,
      child: LineChart(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
        LineChartData(
          minX: 0,
          maxX: data.length - 1,
          minY: 0,
          maxY: axis.top,
          borderData: FlBorderData(show: false),
          gridData: _grid(p, axis.step),
          titlesData: _titles(
            context,
            axis.step,
            (i) => f.bucket(data[i].bucket),
            data.length,
          ),
          lineBarsData: [
            line((b) => b.totals.income, p.income),
            line((b) => b.totals.expense, p.expense, dashed: true),
          ],
          lineTouchData: LineTouchData(
            touchSpotThreshold: 40,
            getTouchedSpotIndicator: (bar, spots) => [
              for (final _ in spots)
                TouchedSpotIndicatorData(
                  FlLine(color: p.textMuted, strokeWidth: 1),
                  FlDotData(
                    getDotPainter: (_, _, bar, _) => FlDotCirclePainter(
                      radius: 5,
                      color: bar.color!,
                      strokeWidth: 2,
                      strokeColor: p.surface,
                    ),
                  ),
                ),
            ],
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => p.surfaceHigh,
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              maxContentWidth: 220,
              tooltipBorder: BorderSide(color: p.outline),
              getTooltipItems: (spots) => [
                for (final spot in spots)
                  LineTooltipItem(
                    '${spot.barIndex == 0 ? s.totalIncome : s.totalExpense}  ${f.money(spot.y.round())}',
                    _tipStyle(context),
                    textAlign: TextAlign.start,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Grouped bars; with [expenseOnly] a single series.
class TotalsBarChart extends StatelessWidget {
  const TotalsBarChart(
    this.data, {
    super.key,
    this.height = 200,
    this.expenseOnly = false,
    this.highlightLast = false,
  });
  final List<BucketTotals> data;
  final double height;
  final bool expenseOnly;
  final bool highlightLast;

  @override
  Widget build(BuildContext context) {
    final p = context.colors, f = context.f, s = context.s;
    final axis = niceAxis(
      data.fold(
        0,
        (m, b) => math.max(
          m,
          expenseOnly
              ? b.totals.expense
              : math.max(b.totals.income, b.totals.expense),
        ),
      ),
    );
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, box) {
          final slot = (box.maxWidth - 44) / data.length;
          final w = (slot * (expenseOnly ? 0.5 : 0.3)).clamp(
            2.0,
            expenseOnly ? 26.0 : 14.0,
          );
          BarChartRodData rod(int v, Color c) => BarChartRodData(
            toY: v.toDouble(),
            color: c,
            width: w,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          );
          return BarChart(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
            BarChartData(
              minY: 0,
              maxY: axis.top,
              alignment: BarChartAlignment.spaceAround,
              borderData: FlBorderData(show: false),
              gridData: _grid(p, axis.step),
              titlesData: _titles(
                context,
                axis.step,
                (i) => f.bucket(data[i].bucket),
                data.length,
              ),
              barGroups: [
                for (final (i, b) in data.indexed)
                  BarChartGroupData(
                    x: i,
                    barsSpace: 2,
                    barRods: [
                      if (!expenseOnly) rod(b.totals.income, p.income),
                      rod(
                        b.totals.expense,
                        highlightLast && i < data.length - 1
                            ? p.expense.withValues(alpha: 0.4)
                            : p.expense,
                      ),
                    ],
                  ),
              ],
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => p.surfaceHigh,
                  tooltipBorder: BorderSide(color: p.outline),
                  fitInsideHorizontally: true,
                  fitInsideVertically: true,
                  maxContentWidth: 220,
                  getTooltipItem: (group, _, _, _) {
                    final b = data[group.x];
                    return BarTooltipItem(
                      [
                        f.bucket(b.bucket),
                        if (!expenseOnly)
                          '${s.totalIncome}  ${f.money(b.totals.income)}',
                        '${s.totalExpense}  ${f.money(b.totals.expense)}',
                      ].join('\n'),
                      _tipStyle(context),
                      textAlign: TextAlign.start,
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class IncomeExpenseLegend extends StatelessWidget {
  const IncomeExpenseLegend({super.key, this.lines = false});
  final bool lines;

  @override
  Widget build(BuildContext context) {
    Widget key(Color c, String label, bool dashed) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!lines)
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: c,
              borderRadius: BorderRadius.circular(3),
            ),
          )
        else
          for (var i = 0; i < (dashed ? 2 : 1); i++)
            Container(
              width: dashed ? 7 : 18,
              height: 3,
              margin: EdgeInsets.only(right: dashed && i == 0 ? 4 : 0),
              decoration: BoxDecoration(
                color: c,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        const SizedBox(width: 6),
        Text(label, style: context.texts.labelSmall),
      ],
    );
    return Wrap(
      spacing: Gap.lg,
      children: [
        key(context.colors.income, context.s.type(.income), false),
        key(context.colors.expense, context.s.type(.expense), true),
      ],
    );
  }
}

class ProgressBar extends StatelessWidget {
  const ProgressBar({
    super.key,
    required this.ratio,
    required this.color,
    this.height = 8,
  });
  final double ratio;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height / 2),
    child: ColoredBox(
      color: context.colors.surfaceHigh,
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: ratio.clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutCubic,
          builder: (_, v, _) => FractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: v,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(height / 2),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
