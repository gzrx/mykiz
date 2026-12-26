import 'package:flutter/material.dart';

import '../../../../core/theme/kiz_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../report_metrics.dart';

/// Facilities ranked by booking volume — the maintenance-priority list.
class FacilityLeaderboard extends StatelessWidget {
  const FacilityLeaderboard({super.key, required this.analytics});

  final List<Map<String, dynamic>> analytics;

  int _int(Map<String, dynamic> m, String k) => (m[k] as num?)?.toInt() ?? 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (analytics.isEmpty) {
      return KizCard(
        padding: const EdgeInsets.all(KizSpacing.lg),
        child: Text('No facility activity in this range.',
            style: theme.textTheme.bodySmall),
      );
    }
    final maxTotal = analytics
        .map((m) => _int(m, 'total'))
        .fold<int>(1, (a, b) => b > a ? b : a);

    return KizCard(
      padding: const EdgeInsets.all(KizSpacing.md),
      child: Column(
        children: [
          for (var i = 0; i < analytics.length; i++)
            _row(context, i + 1, analytics[i], maxTotal),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    int rank,
    Map<String, dynamic> m,
    int maxTotal,
  ) {
    final theme = Theme.of(context);
    final name = m['facilityName']?.toString() ?? '—';
    final total = _int(m, 'total');
    final pct = noShowRate(
      completed: _int(m, 'completed'),
      noShow: _int(m, 'noShow'),
      cancelled: _int(m, 'cancelled'),
    );
    final noShowPct = (pct * 100).round();
    final Color badge = noShowPct >= 15
        ? KizColors.error
        : noShowPct >= 5
            ? KizColors.statusAmber
            : KizColors.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: KizSpacing.sm),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: Text('$rank',
                style: KizFonts.mono(
                    fontSize: 13, fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(name)),
                    Text('$total',
                        style: KizFonts.mono(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(width: KizSpacing.md),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: badge.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'no-show $noShowPct%',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: badge),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: KizSpacing.xs),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (total / maxTotal).clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: KizColors.border,
                    color: KizColors.moss,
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
