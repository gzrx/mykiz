import 'package:admin_web/features/overview/application/overview_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  OverviewCounts counts({
    Metric complaints = const Metric(0),
    Metric bookings = const Metric(0),
    Metric applications = const Metric(0),
    Metric checkIns = const Metric(0),
    Metric blocks = const Metric(0),
  }) =>
      OverviewCounts(
        submittedComplaints: complaints,
        pendingBookings: bookings,
        submittedApplications: applications,
        pendingCheckIns: checkIns,
        nearFullBlocks: blocks,
        fetchedAt: DateTime(2026),
      );

  test('total sums every metric that loaded', () {
    final c = counts(
      complaints: const Metric(2),
      bookings: const Metric(1),
      applications: const Metric(3),
      blocks: const Metric(1),
    );
    expect(c.submittedComplaints.value, 2);
    expect(c.total, 7);
    expect(c.anyFailed, isFalse);
    expect(c.allClear, isFalse);
  });

  test('allClear only when every source loaded and is zero', () {
    expect(counts().allClear, isTrue);
  });

  test('a failed source is not clear and is excluded from the total', () {
    final c = counts(bookings: const Metric.failed(), applications: const Metric(3));
    expect(c.anyFailed, isTrue);
    expect(c.allClear, isFalse); // incomplete data, not "all caught up"
    expect(c.total, 3); // failed metric contributes 0
  });
}
