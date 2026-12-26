import 'package:flutter/material.dart';

import '../../../../core/theme/kiz_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../report_metrics.dart';

/// Four headline booking-health metrics.
class KpiRow extends StatelessWidget {
  const KpiRow({
    super.key,
    required this.total,
    required this.completed,
    required this.noShow,
    required this.cancelled,
    required this.avgUtilization,
    required this.utilizationLabel,
  });

  final int total;
  final int completed;
  final int noShow;
  final int cancelled;
  final double avgUtilization;
  final String utilizationLabel;

  @override
  Widget build(BuildContext context) {
    final completion = completionRate(
      completed: completed,
      noShow: noShow,
      cancelled: cancelled,
    );
    final noShowPct = noShowRate(
      completed: completed,
      noShow: noShow,
      cancelled: cancelled,
    );
    return Wrap(
      spacing: KizSpacing.base,
      runSpacing: KizSpacing.base,
      children: [
        _Kpi(label: 'Total bookings', value: '$total'),
        _Kpi(label: 'Completion rate', value: '${(completion * 100).round()}%'),
        _Kpi(
          label: 'No-show rate',
          value: '${(noShowPct * 100).round()}%',
          warn: noShowPct >= 0.15,
        ),
        _Kpi(
          label: utilizationLabel,
          value: '${avgUtilization.round()}%',
        ),
      ],
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.value, this.warn = false});

  final String label;
  final String value;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 170,
      child: KizCard(
        spineKind: warn ? KizStatusKind.blocked : null,
        padding: const EdgeInsets.all(KizSpacing.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: KizFonts.mono(
                fontSize: 28,
                fontWeight: FontWeight.w600,
                color: warn ? KizColors.error : null,
              ),
            ),
            const SizedBox(height: KizSpacing.xs),
            Text(label, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
