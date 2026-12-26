import 'package:flutter/material.dart';

import '../../../../core/theme/kiz_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../report_metrics.dart';

/// Per-facility saturation for a single, separately-picked day.
class UtilizationList extends StatelessWidget {
  const UtilizationList({
    super.key,
    required this.rows,
    required this.day,
    required this.loading,
    required this.onPickDay,
  });

  final List<Map<String, dynamic>> rows;
  final DateTime day;
  final bool loading;
  final VoidCallback onPickDay;

  Color _bandColor(UtilizationBand band) {
    switch (band) {
      case UtilizationBand.saturated:
        return KizColors.error;
      case UtilizationBand.high:
        return KizColors.statusAmber;
      case UtilizationBand.moderate:
        return KizColors.moss;
      case UtilizationBand.idle:
        return KizColors.border;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sorted = [...rows]..sort((a, b) {
        final pa = (a['utilizationPercent'] as num?)?.toDouble() ?? 0;
        final pb = (b['utilizationPercent'] as num?)?.toDouble() ?? 0;
        return pb.compareTo(pa);
      });
    final label =
        '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Utilization', style: theme.textTheme.titleMedium),
            const SizedBox(width: KizSpacing.md),
            OutlinedButton.icon(
              onPressed: loading ? null : onPickDay,
              icon: const Icon(Icons.event, size: 16),
              label: Text(label),
            ),
          ],
        ),
        const SizedBox(height: KizSpacing.md),
        if (loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: KizSpacing.lg),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (sorted.isEmpty)
          Text('No utilization for this day.',
              style: theme.textTheme.bodySmall)
        else
          KizCard(
            padding: const EdgeInsets.all(KizSpacing.md),
            child: Column(
              children: [for (final r in sorted) _row(theme, r)],
            ),
          ),
      ],
    );
  }

  Widget _row(ThemeData theme, Map<String, dynamic> row) {
    final name = row['facilityName']?.toString() ?? '—';
    final booked = (row['booked'] as num?)?.toInt() ?? 0;
    final capacity = (row['totalCapacity'] as num?)?.toInt() ?? 0;
    final pct = (row['utilizationPercent'] as num?)?.toDouble() ??
        (capacity > 0 ? booked / capacity * 100 : 0);
    final color = _bandColor(utilizationBand(pct));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: KizSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(name)),
              Text('$booked / $capacity  ·  ${pct.round()}%',
                  style: KizFonts.mono(fontSize: 13)),
            ],
          ),
          const SizedBox(height: KizSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (pct / 100).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: KizColors.border,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
