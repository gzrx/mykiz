import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:student_app/features/dashboard/data/module_registry.dart';
import 'package:student_app/features/dashboard/presentation/module_tile.dart';

Widget _host(Widget child) {
  final router = GoRouter(
    initialLocation: '/dashboard',
    routes: [
      GoRoute(path: '/dashboard', builder: (_, __) => Scaffold(body: child)),
      GoRoute(path: '/announcements', builder: (_, __) => const Scaffold(body: Text('Announcements Page'))),
    ],
  );
  return ProviderScope(child: MaterialApp.router(routerConfig: router));
}

ModuleRegistryEntry _entry({Future<String?> Function(WidgetRef)? badge}) =>
    ModuleRegistryEntry(
      label: 'Announcements',
      subtitle: 'Latest campus notices',
      icon: Icons.campaign_outlined,
      routePath: '/announcements',
      badgeProvider: badge,
    );

void main() {
  testWidgets('renders label and subtitle', (tester) async {
    await tester.pumpWidget(_host(ModuleTile(entry: _entry())));
    await tester.pumpAndSettle();
    expect(find.text('Announcements'), findsOneWidget);
    expect(find.text('Latest campus notices'), findsOneWidget);
  });

  testWidgets('shows badge pill when provider returns a value', (tester) async {
    await tester.pumpWidget(_host(ModuleTile(entry: _entry(badge: (_) async => '5'))));
    await tester.pumpAndSettle();
    expect(find.text('5'), findsOneWidget);
  });

  testWidgets('no badge when provider returns null', (tester) async {
    await tester.pumpWidget(_host(ModuleTile(entry: _entry(badge: (_) async => null))));
    await tester.pumpAndSettle();
    expect(find.text('5'), findsNothing);
  });

  testWidgets('tapping card navigates to route', (tester) async {
    await tester.pumpWidget(_host(ModuleTile(entry: _entry())));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(InkWell));
    await tester.pumpAndSettle();
    expect(find.text('Announcements Page'), findsOneWidget);
  });
}
