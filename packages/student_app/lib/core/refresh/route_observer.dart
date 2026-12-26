import 'package:flutter/widgets.dart';

/// Shared route observer; register on the app's Navigator so screens can learn
/// when they regain focus (a pushed route above them was popped).
final RouteObserver<PageRoute<dynamic>> appRouteObserver =
    RouteObserver<PageRoute<dynamic>>();
