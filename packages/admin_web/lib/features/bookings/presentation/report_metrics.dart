/// Pure, UI-free helpers for the Booking Reports tab. Kept separate so the
/// rate math, trend zero-fill, and utilization thresholds are unit-tested
/// without pumping widgets.

/// Fraction (0..1) of resolved bookings that completed. 0 when none resolved.
double completionRate({
  required int completed,
  required int noShow,
  required int cancelled,
}) {
  final resolved = completed + noShow + cancelled;
  return resolved == 0 ? 0 : completed / resolved;
}

/// Fraction (0..1) of resolved bookings that no-showed. 0 when none resolved.
double noShowRate({
  required int completed,
  required int noShow,
  required int cancelled,
}) {
  final resolved = completed + noShow + cancelled;
  return resolved == 0 ? 0 : noShow / resolved;
}

/// One point per booking-trend day.
class TrendPoint {
  const TrendPoint({
    required this.date,
    required this.total,
    required this.completed,
    required this.noShow,
  });

  final DateTime date;
  final int total;
  final int completed;
  final int noShow;
}

String _iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Expands sparse `{date,total,completed,noShow}` maps into a continuous list
/// covering every calendar day in `[from, to]` inclusive; gaps become zeros.
List<TrendPoint> zeroFillTrend(
  List<Map<String, dynamic>> raw,
  DateTime from,
  DateTime to,
) {
  final byDate = {for (final r in raw) r['date'] as String: r};
  final start = DateTime(from.year, from.month, from.day);
  final end = DateTime(to.year, to.month, to.day);
  final out = <TrendPoint>[];
  for (var d = start;
      !d.isAfter(end);
      d = d.add(const Duration(days: 1))) {
    final r = byDate[_iso(d)];
    out.add(TrendPoint(
      date: d,
      total: (r?['total'] as num?)?.toInt() ?? 0,
      completed: (r?['completed'] as num?)?.toInt() ?? 0,
      noShow: (r?['noShow'] as num?)?.toInt() ?? 0,
    ));
  }
  return out;
}

/// Load bands for the per-facility daily utilization view.
enum UtilizationBand { saturated, high, moderate, idle }

UtilizationBand utilizationBand(double percent) {
  if (percent >= 90) return UtilizationBand.saturated;
  if (percent >= 60) return UtilizationBand.high;
  if (percent > 0) return UtilizationBand.moderate;
  return UtilizationBand.idle;
}
