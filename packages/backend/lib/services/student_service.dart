import 'database.dart';

/// Error thrown for invalid student-profile operations.
class StudentException implements Exception {
  const StudentException({
    required this.code,
    required this.message,
    this.statusCode = 400,
  });

  final String code;
  final String message;
  final int statusCode;
}

/// Result of a paginated student list.
class PaginatedStudents {
  const PaginatedStudents({required this.rows, required this.totalItems});
  final List<Map<String, dynamic>> rows;
  final int totalItems;
}

/// Service for student profiles, the admin student directory, and the
/// faculty/programme reference data.
///
/// Accommodation on a profile is always **derived** (never stored): it reads
/// the student's latest accommodation application. Residency is true when that
/// application is `approved` or `checked_in`.
class StudentService {
  static const _levels = {
    'foundation',
    'diploma',
    'undergraduate',
    'postgraduate',
  };
  static const _residentStatuses = "('approved', 'checked_in')";

  // ---------------------------------------------------------------------------
  // Profile read
  // ---------------------------------------------------------------------------

  /// Returns the full profile (identity + personal + studies + derived
  /// accommodation) for [userId], or throws `NOT_FOUND` if there is no student
  /// profile for that id.
  Future<Map<String, dynamic>> getProfile(String userId) async {
    final rows = await Database.query(
      'SELECT u.id, u.identifier, u.name, sp.email, sp.phone, sp.nationality, '
      'sp.id_document, sp.id_document_type, sp.programme, sp.faculty, '
      'sp.study_level, sp.study_year, sp.study_semester, sp.photo_key '
      'FROM users u JOIN student_profiles sp ON sp.user_id = u.id '
      'WHERE u.id = @id',
      parameters: {'id': userId},
    );
    if (rows.isEmpty) {
      throw const StudentException(
        code: 'NOT_FOUND',
        message: 'Student profile not found.',
        statusCode: 404,
      );
    }
    final r = rows.first;
    final accommodation = await _accommodationFor(userId);

    return {
      'userId': r[0] as String,
      'matric': r[1] as String,
      'name': r[2] as String,
      'email': r[3] as String,
      'phone': r[4] as String?,
      'nationality': r[5] as String?,
      'idDocument': r[6] as String?,
      'idDocumentType': r[7] as String?,
      'programme': r[8] as String?,
      'faculty': r[9] as String?,
      'studyLevel': r[10] as String?,
      'studyYear': r[11] as int?,
      'studySemester': r[12] as int?,
      'photoKey': r[13] as String?,
      'accommodation': accommodation,
    };
  }

  /// Derives accommodation from the student's latest application (any status).
  Future<Map<String, dynamic>> _accommodationFor(String userId) async {
    final rows = await Database.query(
      'SELECT a.status, b.name, r.room_number, bd.bed_label '
      'FROM accommodation_applications a '
      'LEFT JOIN blocks b ON b.id = a.assigned_block_id '
      'LEFT JOIN rooms r ON r.id = a.assigned_room_id '
      'LEFT JOIN beds bd ON bd.id = a.assigned_bed_id '
      'WHERE a.student_id = @id '
      'ORDER BY a.updated_at DESC LIMIT 1',
      parameters: {'id': userId},
    );
    if (rows.isEmpty) {
      return {
        'isResident': false,
        'block': null,
        'room': null,
        'bed': null,
        'applicationStatus': null,
      };
    }
    final r = rows.first;
    final status = r[0] as String;
    return {
      'isResident': status == 'approved' || status == 'checked_in',
      'block': r[1] as String?,
      'room': r[2] as String?,
      'bed': r[3] as String?,
      'applicationStatus': status,
    };
  }

  // ---------------------------------------------------------------------------
  // Profile update (student-only, own row)
  // ---------------------------------------------------------------------------

  /// Updates the caller's own profile. [fields] may include: name (users),
  /// email, phone, nationality, idDocument, idDocumentType, programme, faculty,
  /// studyLevel, studyYear, studySemester, photoKey. Matric is immutable.
  ///
  /// Validates study level, id-document type, and that a supplied programme
  /// belongs to the supplied faculty. Returns the refreshed profile.
  Future<Map<String, dynamic>> updateProfile(
    String userId,
    Map<String, dynamic> fields,
  ) async {
    final level = fields['studyLevel'] as String?;
    if (level != null && level.isNotEmpty && !_levels.contains(level)) {
      throw const StudentException(
        code: 'VALIDATION_ERROR',
        message: 'Invalid study level.',
      );
    }
    final docType = fields['idDocumentType'] as String?;
    if (docType != null &&
        docType.isNotEmpty &&
        docType != 'nric' &&
        docType != 'passport') {
      throw const StudentException(
        code: 'VALIDATION_ERROR',
        message: 'Invalid ID document type.',
      );
    }

    final faculty = fields['faculty'] as String?;
    final programme = fields['programme'] as String?;
    if (programme != null && programme.isNotEmpty) {
      if (faculty == null || faculty.isEmpty) {
        throw const StudentException(
          code: 'VALIDATION_ERROR',
          message: 'A faculty is required when a programme is set.',
        );
      }
      final ok = await Database.query(
        'SELECT 1 FROM programmes p JOIN faculties f ON f.id = p.faculty_id '
        'WHERE f.name = @faculty AND p.name = @programme',
        parameters: {'faculty': faculty, 'programme': programme},
      );
      if (ok.isEmpty) {
        throw const StudentException(
          code: 'VALIDATION_ERROR',
          message: 'Programme does not belong to the selected faculty.',
        );
      }
    }

    // Name lives on users; everything else on student_profiles.
    if (fields.containsKey('name')) {
      final name = (fields['name'] as String?)?.trim() ?? '';
      if (name.isEmpty) {
        throw const StudentException(
          code: 'VALIDATION_ERROR',
          message: 'Name cannot be empty.',
        );
      }
      await Database.query(
        'UPDATE users SET name = @name WHERE id = @id',
        parameters: {'name': name, 'id': userId},
      );
    }

    const profileCols = {
      'email': 'email',
      'phone': 'phone',
      'nationality': 'nationality',
      'idDocument': 'id_document',
      'idDocumentType': 'id_document_type',
      'programme': 'programme',
      'faculty': 'faculty',
      'studyLevel': 'study_level',
      'studyYear': 'study_year',
      'studySemester': 'study_semester',
      'photoKey': 'photo_key',
    };
    final sets = <String>[];
    final params = <String, dynamic>{'id': userId};
    for (final entry in profileCols.entries) {
      if (fields.containsKey(entry.key)) {
        sets.add('${entry.value} = @${entry.key}');
        params[entry.key] = fields[entry.key];
      }
    }
    if (sets.isNotEmpty) {
      sets.add('updated_at = NOW()');
      await Database.query(
        'UPDATE student_profiles SET ${sets.join(', ')} WHERE user_id = @id',
        parameters: params,
      );
    }

    return getProfile(userId);
  }

  // ---------------------------------------------------------------------------
  // Admin directory
  // ---------------------------------------------------------------------------

  /// Lists students for the admin directory, filtered and paginated.
  Future<PaginatedStudents> listStudents({
    String? search,
    String? residency,
    String? studyLevel,
    int page = 1,
    int limit = 20,
  }) async {
    final conds = <String>["u.role = 'student'"];
    final params = <String, dynamic>{};

    if (search != null && search.trim().isNotEmpty) {
      conds.add('(u.name ILIKE @q OR u.identifier ILIKE @q)');
      params['q'] = '%${search.trim()}%';
    }
    if (studyLevel != null && studyLevel.isNotEmpty) {
      conds.add('sp.study_level = @level');
      params['level'] = studyLevel;
    }
    final residentExpr = 'EXISTS (SELECT 1 FROM accommodation_applications a '
        'WHERE a.student_id = u.id AND a.status IN $_residentStatuses)';
    if (residency == 'resident') {
      conds.add(residentExpr);
    } else if (residency == 'not_resident') {
      conds.add('NOT $residentExpr');
    }

    final where = 'WHERE ${conds.join(' AND ')}';

    final countResult = await Database.query(
      'SELECT COUNT(*) FROM users u '
      'JOIN student_profiles sp ON sp.user_id = u.id $where',
      parameters: params,
    );
    final totalItems = countResult.first[0] as int;
    final offset = (page - 1) * limit;

    final queryParams = Map<String, dynamic>.from(params)
      ..['limit'] = limit
      ..['offset'] = offset;

    final result = await Database.query(
      'SELECT u.id, u.identifier, u.name, sp.email, sp.programme, '
      '$residentExpr AS is_resident, sp.photo_key '
      'FROM users u JOIN student_profiles sp ON sp.user_id = u.id '
      '$where ORDER BY u.name ASC LIMIT @limit OFFSET @offset',
      parameters: queryParams,
    );

    final rows = [
      for (final r in result)
        {
          'userId': r[0] as String,
          'matric': r[1] as String,
          'name': r[2] as String,
          'email': r[3] as String?,
          'programme': r[4] as String?,
          'isResident': r[5] as bool,
          'photoKey': r[6] as String?,
        },
    ];

    return PaginatedStudents(rows: rows, totalItems: totalItems);
  }

  /// Full detail for one student (admin). Same shape as [getProfile].
  Future<Map<String, dynamic>> getStudentDetail(String id) => getProfile(id);

  // ---------------------------------------------------------------------------
  // Reference data
  // ---------------------------------------------------------------------------

  /// Returns all faculties, each with their nested programmes.
  Future<List<Map<String, dynamic>>> listFaculties() async {
    final result = await Database.query(
      'SELECT f.id, f.name, p.id, p.name '
      'FROM faculties f LEFT JOIN programmes p ON p.faculty_id = f.id '
      'ORDER BY f.name ASC, p.name ASC',
    );

    final byId = <String, Map<String, dynamic>>{};
    final order = <String>[];
    for (final r in result) {
      final fid = r[0] as String;
      final faculty = byId.putIfAbsent(fid, () {
        order.add(fid);
        return {
          'id': fid,
          'name': r[1] as String,
          'programmes': <Map<String, dynamic>>[],
        };
      });
      final pid = r[2] as String?;
      if (pid != null) {
        (faculty['programmes'] as List<Map<String, dynamic>>)
            .add({'id': pid, 'name': r[3] as String});
      }
    }
    return [for (final id in order) byId[id]!];
  }
}
