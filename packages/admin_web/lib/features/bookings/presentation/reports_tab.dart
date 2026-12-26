import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/kiz_theme.dart';
import '../data/bookings_repository.dart';
import 'report_metrics.dart';
import 'widgets/csv_download.dart';
import 'widgets/demand_trend_chart.dart';
import 'widgets/facility_leaderboard.dart';
import 'widgets/kpi_row.dart';
import 'widgets/report_controls.dart';
import 'widgets/status_donut.dart';
import 'widgets/utilization_list.dart';

/// Tab showing booking reports: KPIs, a demand trend, a status breakdown, a
/// facility maintenance-priority leaderboard, and a per-day utilization view.
class ReportsTab extends ConsumerStatefulWidget {
  const ReportsTab({super.key});

  @override
  ConsumerState<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends ConsumerState<ReportsTab> {
  DateTimeRange? _dateRange;
  int? _total;
  Map<String, int> _byStatus = const {};
  List<Map<String, dynamic>> _facilityAnalytics = const [];
  List<Map<String, dynamic>> _trend = const [];
  List<Map<String, dynamic>> _utilization = const [];
  DateTime _utilDay = DateTime.now();
  bool _loading = false;
  bool _loaded = false;
  bool _utilLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Default to the last 7 days and load immediately so the tab opens with
    // real numbers instead of a blank two-step form.
    final now = DateTime.now();
    _dateRange = DateTimeRange(
      start: now.subtract(const Duration(days: 6)),
      end: now,
    );
    _utilDay = now;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadReport();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final range = _dateRange;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(KizSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Booking Reports', style: theme.textTheme.headlineSmall),
          const SizedBox(height: KizSpacing.xs),
          Text(
            'Pick a date range to summarise bookings by status and facility. '
            'Utilization is shown for a separately-picked day.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: KizSpacing.lg),

          // Controls
          if (range != null)
            ReportControls(
              range: range,
              loading: _loading,
              onRangeChanged: (r) {
                setState(() => _dateRange = r);
                _loadReport();
              },
              onRefresh: _loadReport,
              onExport: _exportCsv,
            ),
          const SizedBox(height: KizSpacing.xl),

          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: KizSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            _ErrorNote(message: _error!, onRetry: _loadReport)
          else if (_loaded) ...[
            KpiRow(
              total: _total ?? 0,
              completed: _sumAnalytics('completed'),
              noShow: _sumAnalytics('noShow'),
              cancelled: _sumAnalytics('cancelled'),
              avgUtilization: _avgUtilization(),
              utilizationLabel: _utilizationLabel(),
            ),
            const SizedBox(height: KizSpacing.xxl),
            _trendAndDonut(),
            const SizedBox(height: KizSpacing.xxl),
            _priorityAndUtilization(theme),
          ],
        ],
      ),
    );
  }

  int _sumAnalytics(String key) => _facilityAnalytics.fold<int>(
      0, (a, m) => a + ((m[key] as num?)?.toInt() ?? 0));

  double _avgUtilization() {
    if (_utilization.isEmpty) return 0;
    final sum = _utilization.fold<double>(
        0, (a, m) => a + ((m['utilizationPercent'] as num?)?.toDouble() ?? 0));
    return sum / _utilization.length;
  }

  /// Labels the avg-utilization KPI with the separately-picked [_utilDay],
  /// since that figure is single-day while the other KPI cards are scoped
  /// to the selected date range.
  String _utilizationLabel() {
    final now = DateTime.now();
    final isToday = _utilDay.year == now.year &&
        _utilDay.month == now.month &&
        _utilDay.day == now.day;
    return isToday
        ? 'Avg utilization · today'
        : 'Avg utilization · ${_utilDay.month}/${_utilDay.day}';
  }

  Widget _trendAndDonut() {
    final points = zeroFillTrend(_trend, _dateRange!.start, _dateRange!.end);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 720;
        final trend = DemandTrendChart(
          points: points,
          onDateSelected: _selectUtilDay,
        );
        final donut = StatusDonut(byStatus: _byStatus);
        if (!wide) {
          return Column(children: [
            trend,
            const SizedBox(height: KizSpacing.lg),
            donut,
          ]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: trend),
            const SizedBox(width: KizSpacing.lg),
            Expanded(flex: 2, child: donut),
          ],
        );
      },
    );
  }

  /// Maintenance-priority leaderboard and the utilization view side-by-side on
  /// wide screens, stacked on narrow ones.
  Widget _priorityAndUtilization(ThemeData theme) {
    final leaderboard = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Maintenance priority — busiest facilities first',
            style: theme.textTheme.titleMedium),
        const SizedBox(height: KizSpacing.md),
        FacilityLeaderboard(analytics: _facilityAnalytics),
      ],
    );
    final utilization = UtilizationList(
      rows: _utilization,
      day: _utilDay,
      loading: _utilLoading,
      onPickDay: _pickUtilDay,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 720;
        if (!wide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              leaderboard,
              const SizedBox(height: KizSpacing.xxl),
              utilization,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: leaderboard),
            const SizedBox(width: KizSpacing.lg),
            Expanded(child: utilization),
          ],
        );
      },
    );
  }

  // --- Data ---

  /// Loads utilization for a day tapped on the demand-trend chart.
  void _selectUtilDay(DateTime day) {
    setState(() => _utilDay = day);
    _loadUtilization();
  }

  Future<void> _exportCsv() async {
    final range = _dateRange;
    if (range == null) return;
    try {
      final repo = ref.read(bookingsRepositoryProvider);
      final bytes = await repo.exportBookingsCsv(
        from: _toIso(range.start),
        to: _toIso(range.end),
      );
      downloadBookingsCsv(
          bytes, 'bookings_${_toIso(range.start)}_${_toIso(range.end)}.csv');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Export failed. Try again.')),
        );
      }
    }
  }

  Future<void> _pickUtilDay() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _utilDay,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() => _utilDay = picked);
      await _loadUtilization();
    }
  }

  Future<void> _loadReport() async {
    final range = _dateRange;
    if (range == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final repo = ref.read(bookingsRepositoryProvider);
      final from = _toIso(range.start);
      final to = _toIso(range.end);

      final results = await Future.wait([
        repo.getBookingSummary(from: from, to: to),
        repo.getFacilityAnalytics(from: from, to: to),
        repo.getBookingTrend(from: from, to: to),
      ]);
      final summary = results[0] as Map<String, dynamic>;
      final analytics = results[1] as List<Map<String, dynamic>>;
      final trend = results[2] as List<Map<String, dynamic>>;

      setState(() {
        _total = (summary['total'] as num?)?.toInt() ?? 0;
        _byStatus = _asIntMap(summary['byStatus']);
        _facilityAnalytics = analytics;
        _trend = trend;
        _loaded = true;
        _loading = false;
      });
      await _loadUtilization();
    } catch (_) {
      setState(() {
        _error = 'Failed to load report. Tap refresh to try again.';
        _loading = false;
      });
    }
  }

  /// Loads the utilization snapshot for the separately-picked [_utilDay].
  Future<void> _loadUtilization() async {
    setState(() => _utilLoading = true);
    try {
      final repo = ref.read(bookingsRepositoryProvider);
      final util = await repo.getDailyUtilization(date: _toIso(_utilDay));
      setState(() {
        _utilization = util;
        _utilLoading = false;
      });
    } catch (_) {
      setState(() => _utilLoading = false);
    }
  }

  Map<String, int> _asIntMap(Object? raw) {
    if (raw is! Map) return const {};
    return {
      for (final e in raw.entries)
        e.key.toString(): (e.value as num?)?.toInt() ?? 0,
    };
  }

  String _toIso(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            message,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: KizColors.error),
          ),
        ),
        const SizedBox(width: KizSpacing.base),
        OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    );
  }
}
