import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/auth_repository.dart'; // apiClientProvider

/// A single actionable count together with whether its source loaded.
///
/// A failed source is distinct from a genuine zero: the Overview surfaces the
/// difference so an admin never mistakes "couldn't load" for "nothing pending".
class Metric {
  const Metric(this.value) : failed = false;
  const Metric.failed()
      : value = 0,
        failed = true;

  final int value;
  final bool failed;
}

/// Actionable counts surfaced on the Overview landing page.
class OverviewCounts {
  const OverviewCounts({
    required this.submittedComplaints,
    required this.pendingBookings,
    required this.submittedApplications,
    required this.pendingCheckIns,
    required this.nearFullBlocks,
    required this.fetchedAt,
  });

  final Metric submittedComplaints;
  final Metric pendingBookings;
  final Metric submittedApplications;
  final Metric pendingCheckIns;
  final Metric nearFullBlocks;

  /// When this snapshot was assembled — powers the "Updated HH:mm" stamp.
  final DateTime fetchedAt;

  List<Metric> get _all => [
        submittedComplaints,
        pendingBookings,
        submittedApplications,
        pendingCheckIns,
        nearFullBlocks,
      ];

  /// Sum of every metric that loaded successfully.
  int get total => _all.fold(0, (s, m) => s + m.value);

  /// True if any source failed to load — the snapshot is incomplete.
  bool get anyFailed => _all.any((m) => m.failed);

  /// True only when every source loaded and reported zero.
  bool get allClear => !anyFailed && total == 0;
}

/// Fetches all actionable counts. Each source is fetched independently and in
/// parallel; a failing source degrades to [Metric.failed] (surfaced in the UI)
/// rather than a silent zero or a whole-page failure.
final overviewCountsProvider = FutureProvider<OverviewCounts>((ref) async {
  final api = ref.watch(apiClientProvider);

  Future<Metric> safe(Future<int> Function() f) async {
    try {
      return Metric(await f());
    } catch (_) {
      return const Metric.failed();
    }
  }

  int metaTotal(Map<String, dynamic> resp) {
    final meta = resp['meta'] as Map<String, dynamic>?;
    return (meta?['totalItems'] as int?) ?? 0;
  }

  final results = await Future.wait([
    // Server-side status filter + meta.totalItems — the true submitted count,
    // not a client-side filter of the first 100 rows.
    safe(() async =>
        (await api.listComplaints(status: 'submitted', limit: 1))
            .meta
            .totalItems),
    safe(() async =>
        (await api.listAllBookings(status: 'pending', limit: 1))
            .meta
            .totalItems),
    safe(() async =>
        metaTotal(await api.listApplications(status: 'submitted', limit: 1))),
    // "Pending check-ins" = approved applications awaiting check-in.
    safe(() async =>
        metaTotal(await api.listApplications(status: 'approved', limit: 1))),
    safe(() async {
      final blocks = await api.listBlocks();
      // Fetch every block's occupancy concurrently instead of N sequential
      // round-trips.
      final occupancies =
          await Future.wait(blocks.map((b) => api.getOccupancy(b.id)));
      var count = 0;
      for (final rooms in occupancies) {
        final total = rooms.fold<int>(0, (s, r) => s + r.total);
        final occupied = rooms.fold<int>(0, (s, r) => s + r.occupied);
        if (total > 0 && occupied / total >= 0.8) count++;
      }
      return count;
    }),
  ]);

  return OverviewCounts(
    submittedComplaints: results[0],
    pendingBookings: results[1],
    submittedApplications: results[2],
    pendingCheckIns: results[3],
    nearFullBlocks: results[4],
    fetchedAt: DateTime.now(),
  );
});
