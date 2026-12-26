import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_core/shared_core.dart';
import 'package:student_app/features/auth/application/auth_provider.dart';
import 'package:student_app/features/auth/data/session_store.dart';
import 'package:student_app/features/profile/application/profile_provider.dart';
import 'package:student_app/features/profile/presentation/profile_screen.dart';

/// The screen reads the user's identity from [myProfileProvider] (a
/// [StudentProfile]); logout goes through [authProvider.notifier]. Both are
/// stubbed so the widget never touches the network.
class _SpyAuthNotifier extends AuthNotifier {
  _SpyAuthNotifier()
      : super(_FakeApiClient(), SessionStore(storage: _FakeStore()));
  bool logoutCalled = false;
  @override
  Future<void> logout() async => logoutCalled = true;
}

class _FakeApiClient extends Fake implements MyKizApiClient {}

class _FakeStore implements SessionKeyValueStore {
  final Map<String, String> _m = {};
  @override
  Future<void> write(String k, String v) async => _m[k] = v;
  @override
  Future<String?> read(String k) async => _m[k];
  @override
  Future<void> delete(String k) async => _m.remove(k);
}

const _profile = StudentProfile(
  userId: '1',
  matric: 'A123456',
  name: 'Ahmad Zaki',
  email: 'ahmad@siswa.ukm.edu.my',
  accommodation: StudentAccommodation(isResident: false),
);

Override _profileData([StudentProfile p = _profile]) =>
    myProfileProvider.overrideWith((ref) => p);

Override _profileError() => myProfileProvider
    .overrideWith((ref) => Future<StudentProfile>.error('boom'));

Widget _host(List<Override> overrides) => ProviderScope(
      overrides: overrides,
      child: const MaterialApp(home: ProfileScreen()),
    );

void main() {
  testWidgets('renders name and matric from the loaded profile',
      (tester) async {
    await tester.pumpWidget(_host([
      _profileData(),
      authProvider.overrideWith((_) => _SpyAuthNotifier()),
    ]));
    await tester.pumpAndSettle();

    expect(find.text('Ahmad Zaki'), findsOneWidget);
    expect(find.text('A123456'), findsOneWidget);
  });

  testWidgets('logout confirm dialog calls logout', (tester) async {
    final spy = _SpyAuthNotifier();
    await tester.pumpWidget(_host([
      _profileData(),
      authProvider.overrideWith((_) => spy),
    ]));
    await tester.pumpAndSettle();

    final logoutBtn = find.widgetWithText(ElevatedButton, 'Log out');
    await tester.ensureVisible(logoutBtn); // button sits at the bottom of a scroll view
    await tester.tap(logoutBtn);
    await tester.pumpAndSettle();
    expect(find.text('Log out?'), findsOneWidget); // dialog title

    await tester.tap(find.widgetWithText(TextButton, 'Log out'));
    await tester.pumpAndSettle();
    expect(spy.logoutCalled, isTrue);
  });

  testWidgets('profile load error renders retry state without crashing',
      (tester) async {
    await tester.pumpWidget(_host([
      _profileError(),
      authProvider.overrideWith((_) => _SpyAuthNotifier()),
    ]));
    await tester.pumpAndSettle();

    expect(find.text('Could not load your profile.'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Retry'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('scrolls without overflow on a short viewport', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_host([
      _profileData(),
      authProvider.overrideWith((_) => _SpyAuthNotifier()),
    ]));
    await tester.pumpAndSettle();

    expect(find.text('Ahmad Zaki'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
