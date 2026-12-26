import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../../auth/data/auth_repository.dart';

/// Repository for the admin student-management module.
class StudentsRepository {
  const StudentsRepository(this._client);

  final MyKizApiClient _client;

  /// Paginated, filterable student directory.
  Future<PaginatedResponse<StudentSummary>> listStudents({
    int page = 1,
    int limit = 20,
    String? search,
    String? residency,
    String? studyLevel,
  }) {
    return _client.listStudents(
      page: page,
      limit: limit,
      search: search,
      residency: residency,
      studyLevel: studyLevel,
    );
  }

  /// Full profile for one student.
  Future<StudentProfile> getStudent(String id) => _client.getStudent(id);

  /// Retrieves a stored image (e.g. profile photo) by its key.
  Future<Uint8List> getImage(String key) => _client.getImage(key);
}

/// Provider for the [StudentsRepository].
final studentsRepositoryProvider = Provider<StudentsRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return StudentsRepository(client);
});
