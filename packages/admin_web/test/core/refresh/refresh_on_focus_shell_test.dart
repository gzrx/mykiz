import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:admin_web/core/refresh/route_observer.dart';
import 'package:admin_web/core/refresh/refresh_on_focus.dart';

/// A list screen that lives INSIDE a StatefulShellBranch and uses the mixin.
/// It counts how many times [onFocusRefresh] fires and offers a button that
/// pushes a detail route onto the SAME branch navigator.
class _ListScreen extends StatefulWidget {
  const _ListScreen({required this.onRefresh});
  final VoidCallback onRefresh;
  @override
  State<_ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<_ListScreen>
    with RefreshOnFocus<_ListScreen> {
  @override
  Future<void> onFocusRefresh() async => widget.onRefresh();
  @override
  Widget build(BuildContext c) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => c.push('/list/detail'),
            child: const Text('open detail'),
          ),
        ),
      );
}

class _DetailScreen extends StatelessWidget {
  const _DetailScreen();
  @override
  Widget build(BuildContext c) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => c.pop(),
            child: const Text('close detail'),
          ),
        ),
      );
}

/// Builds a router that mirrors admin_web's real topology: a
/// [StatefulShellRoute.indexedStack] whose single branch runs its OWN
/// Navigator. The [attachBranchObserver] flag toggles the fix under test — a
/// DISTINCT observer instance on the branch navigator (a NavigatorObserver
/// can attach to only one Navigator, so the branch cannot reuse the root's
/// [appRouteObserver]).
GoRouter _shellRouter({
  required VoidCallback onRefresh,
  required bool attachBranchObserver,
}) {
  return GoRouter(
    initialLocation: '/list',
    // Root-navigator observer — this is what the original wiring set. It only
    // ever observes the ROOT navigator, never the branch navigators.
    observers: [appRouteObserver],
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => navigationShell,
        branches: [
          StatefulShellBranch(
            // The fix: the branch navigator needs its OWN observer instance.
            observers: attachBranchObserver
                ? [RouteObserver<PageRoute<dynamic>>()]
                : null,
            routes: [
              GoRoute(
                path: '/list',
                builder: (_, __) => _ListScreen(onRefresh: onRefresh),
                routes: [
                  GoRoute(
                    path: 'detail',
                    builder: (_, __) => const _DetailScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

Future<void> _drivePushPop(WidgetTester t) async {
  await t.tap(find.text('open detail'));
  await t.pumpAndSettle();
  expect(find.text('close detail'), findsOneWidget);
  await t.tap(find.text('close detail'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
      'WITHOUT a branch observer, popping a branch detail route does NOT '
      'refire onFocusRefresh (root-only observer never reaches the branch)',
      (t) async {
    var refreshes = 0;
    final router = _shellRouter(
      onRefresh: () => refreshes++,
      attachBranchObserver: false,
    );
    addTearDown(router.dispose);
    await t.pumpWidget(MaterialApp.router(routerConfig: router));
    await t.pumpAndSettle();

    await _drivePushPop(t);

    expect(refreshes, 0);
  });

  testWidgets(
      'WITH a branch observer, popping a branch detail route refires '
      'onFocusRefresh on the list screen exactly once', (t) async {
    var refreshes = 0;
    final router = _shellRouter(
      onRefresh: () => refreshes++,
      attachBranchObserver: true,
    );
    addTearDown(router.dispose);
    await t.pumpWidget(MaterialApp.router(routerConfig: router));
    await t.pumpAndSettle();

    await _drivePushPop(t);

    expect(refreshes, 1);
  });
}
