import 'package:flutter/material.dart';

import '../../../../core/theme/kiz_theme.dart';

/// Date-range presets + custom picker + refresh + CSV export.
class ReportControls extends StatelessWidget {
  const ReportControls({
    super.key,
    required this.range,
    required this.loading,
    required this.onRangeChanged,
    required this.onRefresh,
    required this.onExport,
  });

  final DateTimeRange range;
  final bool loading;
  final void Function(DateTimeRange) onRangeChanged;
  final VoidCallback onRefresh;
  final VoidCallback onExport;

  DateTimeRange _lastDays(int n) {
    final now = DateTime.now();
    return DateTimeRange(start: now.subtract(Duration(days: n - 1)), end: now);
  }

  DateTimeRange _thisMonth() {
    final now = DateTime.now();
    return DateTimeRange(start: DateTime(now.year, now.month), end: now);
  }

  String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickCustom(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: range,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 30)),
    );
    if (picked != null) onRangeChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: KizSpacing.base,
      runSpacing: KizSpacing.base,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton(
          onPressed: loading ? null : () => onRangeChanged(_lastDays(7)),
          child: const Text('7d'),
        ),
        OutlinedButton(
          onPressed: loading ? null : () => onRangeChanged(_lastDays(30)),
          child: const Text('30d'),
        ),
        OutlinedButton(
          onPressed: loading ? null : () => onRangeChanged(_thisMonth()),
          child: const Text('This month'),
        ),
        OutlinedButton.icon(
          onPressed: loading ? null : () => _pickCustom(context),
          icon: const Icon(Icons.date_range, size: 18),
          label: Text('${_iso(range.start)} → ${_iso(range.end)}'),
        ),
        ElevatedButton.icon(
          onPressed: loading ? null : onRefresh,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Refresh'),
        ),
        OutlinedButton.icon(
          onPressed: loading ? null : onExport,
          icon: const Icon(Icons.download, size: 18),
          label: const Text('Export CSV'),
        ),
      ],
    );
  }
}
