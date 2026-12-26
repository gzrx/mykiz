import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/core/refresh/route_observer.dart';
import 'package:student_app/core/refresh/refresh_on_focus.dart';

class _Probe extends StatefulWidget {
  const _Probe({required this.onRefresh});
  final VoidCallback onRefresh;
  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> with RefreshOnFocus<_Probe> {
  @override
  Future<void> onFocusRefresh() async => widget.onRefresh();
  @override
  Widget build(BuildContext c) => const SizedBox();
}

/// Inherited widget used to force extra `didChangeDependencies` calls on a
/// dependent State without pushing/popping routes.
class _Dep extends InheritedWidget {
  const _Dep({required this.value, required super.child});
  final int value;
  static int of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<_Dep>()!.value;
  @override
  bool updateShouldNotify(_Dep old) => old.value != value;
}

class _DepProbe extends StatefulWidget {
  const _DepProbe({required this.onRefresh});
  final VoidCallback onRefresh;
  @override
  State<_DepProbe> createState() => _DepProbeState();
}

class _DepProbeState extends State<_DepProbe> with RefreshOnFocus<_DepProbe> {
  @override
  Future<void> onFocusRefresh() async => widget.onRefresh();
  @override
  Widget build(BuildContext c) {
    // Depend on _Dep so its changes re-fire didChangeDependencies on this State.
    _Dep.of(c);
    return const SizedBox();
  }
}

void main() {
  testWidgets('onFocusRefresh fires when a pushed route is popped', (t) async {
    var refreshes = 0;
    final key = GlobalKey<NavigatorState>();
    await t.pumpWidget(MaterialApp(
      navigatorKey: key,
      navigatorObservers: [appRouteObserver],
      home: _Probe(onRefresh: () => refreshes++),
    ));
    // push then pop a second route → didPopNext on the probe
    key.currentState!.push(MaterialPageRoute(builder: (_) => const Text('x')));
    await t.pumpAndSettle();
    key.currentState!.pop();
    await t.pumpAndSettle();
    expect(refreshes, 1);
  });

  testWidgets(
      'app-resume fires onFocusRefresh exactly once despite repeated '
      'didChangeDependencies', (t) async {
    var refreshes = 0;
    final rebuild = ValueNotifier<int>(0);
    addTearDown(rebuild.dispose);

    await t.pumpWidget(MaterialApp(
      navigatorObservers: [appRouteObserver],
      home: ValueListenableBuilder<int>(
        valueListenable: rebuild,
        builder: (_, v, __) =>
            _Dep(value: v, child: _DepProbe(onRefresh: () => refreshes++)),
      ),
    ));

    // Force extra didChangeDependencies calls on the probe. With the old
    // unguarded code each of these appended a duplicate WidgetsBindingObserver.
    rebuild.value = 1;
    await t.pump();
    rebuild.value = 2;
    await t.pump();

    // A single app-resume must trigger exactly one refresh (not one-per
    // didChangeDependencies). Transition through inactive so the resumed
    // change is guaranteed to dispatch.
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();

    expect(refreshes, 1);
  });
}
