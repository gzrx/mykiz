import 'package:admin_web/core/theme/kiz_theme.dart';
import 'package:admin_web/features/overview/application/overview_providers.dart';
import 'package:admin_web/features/overview/presentation/overview_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

OverviewCounts _counts({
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
      fetchedAt: DateTime(2026, 1, 1, 14, 32),
    );

Future<void> _pump(WidgetTester tester, OverviewCounts counts) async {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, __) => const OverviewScreen()),
      GoRoute(path: '/complaints', builder: (_, __) => const SizedBox()),
      GoRoute(path: '/bookings', builder: (_, __) => const SizedBox()),
      GoRoute(path: '/accommodation', builder: (_, __) => const SizedBox()),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        overviewCountsProvider.overrideWith((ref) async => counts),
      ],
      child: MaterialApp.router(
        theme: KizTheme.lightTheme,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders counts and the updated stamp', (tester) async {
    await _pump(tester, _counts(complaints: const Metric(3)));
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Submitted complaints'), findsOneWidget);
    expect(find.text('Updated 14:32'), findsOneWidget);
  });

  testWidgets('shows the all-caught-up banner when every count is zero',
      (tester) async {
    await _pump(tester, _counts());
    expect(
      find.text('All caught up. Nothing needs your attention right now.'),
      findsOneWidget,
    );
  });

  testWidgets('a failed source renders a dash, not a zero', (tester) async {
    await _pump(tester, _counts(bookings: const Metric.failed()));
    expect(find.text('—'), findsOneWidget);
    expect(find.text("Couldn't load"), findsOneWidget);
    expect(
      find.text("Some figures couldn't load — refresh to retry."),
      findsOneWidget,
    );
    // A failed source must not be mistaken for "all caught up".
    expect(
      find.text('All caught up. Nothing needs your attention right now.'),
      findsNothing,
    );
  });
}
