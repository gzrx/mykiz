import 'package:flutter/widgets.dart';

/// Route observer for the ROOT navigator (login + the shell container). Screens
/// that live at the root can rely on this; branch screens use a per-branch
/// observer instead (see [createRouteObserver]).
final RouteObserver<PageRoute<dynamic>> appRouteObserver =
    RouteObserver<PageRoute<dynamic>>();

/// Creates a fresh [RouteObserver] for a single [Navigator].
///
/// admin_web's router is a [StatefulShellRoute], which builds a SEPARATE
/// Navigator per branch. A [NavigatorObserver] instance can attach to only
/// ONE Navigator, so each branch must get its own observer instance — they
/// cannot share [appRouteObserver] or each other's. `RefreshOnFocus` then
/// resolves whichever observer is attached to the screen's own navigator.
RouteObserver<PageRoute<dynamic>> createRouteObserver() =>
    RouteObserver<PageRoute<dynamic>>();
