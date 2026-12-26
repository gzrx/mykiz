import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../../auth/application/auth_provider.dart';

/// Loads the authenticated student's own profile (identity + personal +
/// studies + derived accommodation).
final myProfileProvider = FutureProvider.autoDispose<StudentProfile>((ref) async {
  final api = ref.watch(apiClientProvider);
  return api.getMyProfile();
});

/// Loads faculties with nested programmes for the edit-profile dropdowns.
final facultiesProvider = FutureProvider.autoDispose<List<Faculty>>((ref) async {
  final api = ref.watch(apiClientProvider);
  return api.listFaculties();
});

/// Fetches a stored image (e.g. profile photo) by its object key.
final profileImageProvider =
    FutureProvider.family<Uint8List, String>((ref, key) async {
  final api = ref.watch(apiClientProvider);
  return api.getImage(key);
});
