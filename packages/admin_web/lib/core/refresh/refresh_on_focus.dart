import 'package:flutter/widgets.dart';

/// Re-fetches a screen's data when it regains focus (a route above it was
/// popped) or when the app returns to the foreground. Host provides the fetch.
///
/// Unlike the student app (a single flat Navigator), admin_web uses a
/// [StatefulShellRoute] which builds a SEPARATE Navigator per branch, each
/// with its OWN observers list. A [NavigatorObserver] instance can attach to
/// only one Navigator, so there is no single app-wide observer that reaches
/// every screen. This mixin therefore resolves the [RouteObserver] from the
/// screen's OWN nearest Navigator (see `createRouteObserver` / app_router).
mixin RefreshOnFocus<T extends StatefulWidget> on State<T>
    implements RouteAware {
  final _binding = _ResumeBinding();
  RouteObserver<PageRoute<dynamic>>? _observer;

  /// Implement to re-load the screen's data.
  Future<void> onFocusRefresh();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      final observer = _resolveRouteObserver();
      if (observer != null) {
        // If we resolved a different observer than before, drop the old
        // subscription first. In practice a screen's navigator (and thus its
        // observer) is stable for the State's lifetime.
        if (!identical(observer, _observer)) {
          _observer?.unsubscribe(this);
          _observer = observer;
        }
        // subscribe() de-dupes on a Set, so repeat calls across multiple
        // didChangeDependencies are harmless.
        observer.subscribe(this, route);
      }
    }
    _binding.attach(onFocusRefresh);
  }

  /// Finds the [RouteObserver] attached to this screen's nearest [Navigator].
  ///
  /// Returns null when the host Navigator has no [RouteObserver] (route-pop
  /// refresh is then unavailable, but app-resume still works).
  RouteObserver<PageRoute<dynamic>>? _resolveRouteObserver() {
    final navigator = Navigator.maybeOf(context);
    if (navigator == null) return null;
    for (final observer in navigator.widget.observers) {
      if (observer is RouteObserver<PageRoute<dynamic>>) {
        return observer;
      }
    }
    return null;
  }

  @override
  void dispose() {
    _observer?.unsubscribe(this);
    _binding.detach();
    super.dispose();
  }

  @override
  void didPopNext() => onFocusRefresh();

  @override
  void didPush() {}
  @override
  void didPop() {}
  @override
  void didPushNext() {}
}

/// Fires [_onResume] when the app returns to foreground.
class _ResumeBinding with WidgetsBindingObserver {
  Future<void> Function()? _onResume;
  bool _attached = false;
  void attach(Future<void> Function() cb) {
    _onResume = cb;
    // Idempotent: didChangeDependencies can fire multiple times per State
    // lifetime. WidgetsBinding's observer list is a plain List, so calling
    // addObserver again would register a DUPLICATE, firing onFocusRefresh N×
    // per resume and leaking observers past dispose (which removes only one).
    if (_attached) return;
    _attached = true;
    WidgetsBinding.instance.addObserver(this);
  }
  void detach() {
    if (!_attached) return;
    _attached = false;
    WidgetsBinding.instance.removeObserver(this);
    _onResume = null;
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _onResume?.call();
  }
}
