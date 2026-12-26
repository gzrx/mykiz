import 'package:flutter/widgets.dart';
import 'route_observer.dart';

/// Re-fetches a screen's data when it regains focus (a route above it was
/// popped) or when the app returns to the foreground. Host provides the fetch.
mixin RefreshOnFocus<T extends StatefulWidget> on State<T>
    implements RouteAware {
  final _binding = _ResumeBinding();

  /// Implement to re-load the screen's data.
  Future<void> onFocusRefresh();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      appRouteObserver.subscribe(this, route);
    }
    _binding.attach(onFocusRefresh);
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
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
