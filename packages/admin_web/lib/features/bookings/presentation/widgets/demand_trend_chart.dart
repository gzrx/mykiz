import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/kiz_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../report_metrics.dart';

/// Bookings-per-day line with a no-show overlay across the report range.
///
/// Tapping a day on the line reports that day's date via [onDateSelected] so
/// the caller can drive the utilization view from the chart.
class DemandTrendChart extends StatelessWidget {
  const DemandTrendChart({super.key, required this.points, this.onDateSelected});

  final List<TrendPoint> points;
  final ValueChanged<DateTime>? onDateSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (points.isEmpty) {
      return KizCard(
        padding: const EdgeInsets.all(KizSpacing.lg),
        child:
            Text('No bookings in this range.', style: theme.textTheme.bodySmall),
      );
    }

    double maxY = 1;
    for (final p in points) {
      if (p.total > maxY) maxY = p.total.toDouble();
    }

    FlSpot spot(int i, int v) => FlSpot(i.toDouble(), v.toDouble());

    return KizCard(
      padding: const EdgeInsets.all(KizSpacing.lg),
      child: SizedBox(
        height: 200,
        child: LineChart(
          LineChartData(
            minY: 0,
            maxY: maxY + 1,
            lineTouchData: LineTouchData(
              // Report the tapped day so the caller can load its utilization.
              touchCallback: (event, response) {
                if (onDateSelected == null || event is! FlTapUpEvent) return;
                final spots = response?.lineBarSpots;
                if (spots == null || spots.isEmpty) return;
                final i = spots.first.spotIndex;
                if (i >= 0 && i < points.length) {
                  onDateSelected!(points[i].date);
                }
              },
            ),
            gridData: const FlGridData(show: true, drawVerticalLine: false),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: true, reservedSize: 28),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: (points.length / 6).ceilToDouble().clamp(1, 999),
                  getTitlesWidget: (value, meta) {
                    final i = value.toInt();
                    if (i < 0 || i >= points.length) {
                      return const SizedBox.shrink();
                    }
                    final d = points[i].date;
                    return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${d.month}/${d.day}',
                        style: theme.textTheme.bodySmall,
                      ),
                    );
                  },
                ),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                isCurved: true,
                color: KizColors.moss,
                barWidth: 2,
                dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(
                  show: true,
                  color: KizColors.moss.withValues(alpha: 0.12),
                ),
                spots: [
                  for (var i = 0; i < points.length; i++)
                    spot(i, points[i].total),
                ],
              ),
              LineChartBarData(
                isCurved: true,
                color: KizColors.error,
                barWidth: 1.5,
                dotData: const FlDotData(show: false),
                spots: [
                  for (var i = 0; i < points.length; i++)
                    spot(i, points[i].noShow),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
