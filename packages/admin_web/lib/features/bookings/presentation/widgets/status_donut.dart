import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/kiz_theme.dart';
import '../../../../core/widgets/widgets.dart';

/// Donut of booking counts by status with a legend and centered total.
class StatusDonut extends StatelessWidget {
  const StatusDonut({super.key, required this.byStatus});

  final Map<String, int> byStatus;

  static const _order = [
    'pending',
    'confirmed',
    'completed',
    'no_show',
    'cancelled',
    'rejected',
  ];

  Color _colorFor(String status) {
    switch (status) {
      case 'completed':
        return KizColors.moss;
      case 'confirmed':
        return KizColors.secondary;
      case 'pending':
        return KizColors.statusAmber;
      case 'no_show':
        return KizColors.error;
      case 'cancelled':
        return KizColors.border;
      case 'rejected':
        return KizColors.cork;
      default:
        return KizColors.border;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = [
      for (final k in _order)
        if ((byStatus[k] ?? 0) > 0) MapEntry(k, byStatus[k]!),
    ];
    final total = entries.fold<int>(0, (a, e) => a + e.value);

    if (total == 0) {
      return KizCard(
        padding: const EdgeInsets.all(KizSpacing.lg),
        child: Text('No bookings in this range.',
            style: theme.textTheme.bodySmall),
      );
    }

    return KizCard(
      padding: const EdgeInsets.all(KizSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 140,
            height: 140,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 44,
                    sections: [
                      for (final e in entries)
                        PieChartSectionData(
                          value: e.value.toDouble(),
                          color: _colorFor(e.key),
                          radius: 22,
                          showTitle: false,
                        ),
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('$total',
                        style: KizFonts.mono(
                            fontSize: 22, fontWeight: FontWeight.w600)),
                    Text('total', style: theme.textTheme.bodySmall),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: KizSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final e in entries)
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: KizSpacing.xs),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: _colorFor(e.key),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: KizSpacing.sm),
                        Expanded(
                            child: Text(KizStatusMapper.booking(e.key).$2)),
                        Text('${e.value}',
                            style: KizFonts.mono(fontSize: 13)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
