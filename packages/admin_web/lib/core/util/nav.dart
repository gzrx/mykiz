import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Navigation helpers for the admin shell.
extension AdminNav on BuildContext {
  /// Pops the current route if there is something to pop back to (i.e. we got
  /// here via [GoRouter.push]); otherwise navigates to [fallback]. This keeps
  /// back buttons working both for in-app drill-downs and for pages opened
  /// directly by URL (a hard refresh or a deep link).
  void backOr(String fallback) => canPop() ? pop() : go(fallback);
}
