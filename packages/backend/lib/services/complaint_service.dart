import 'dart:io';
import 'dart:typed_data';

import 'package:minio_new/minio.dart';
import 'package:shared_core/shared_core.dart';
import 'package:uuid/uuid.dart';

import 'database.dart';

/// Exception thrown by [ComplaintService] for domain-specific errors.
class ComplaintException implements Exception {
  const ComplaintException({
    required this.code,
    required this.message,
    this.statusCode = 400,
  });

  final String code;
  final String message;
  final int statusCode;
}

/// A single image to attach to a complaint: raw [bytes] plus its [mime] type.
typedef ComplaintImage = ({Uint8List bytes, String mime});

/// Result of a paginated complaint list query.
class PaginatedComplaints {
  const PaginatedComplaints({
    required this.complaints,
    required this.meta,
  });

  final List<Complaint> complaints;
  final PaginationMeta meta;
}

/// Service responsible for complaint submission, retrieval, editing (while
/// awaiting review), status transitions, and the audit trail.
class ComplaintService {
  ComplaintService({Minio? minioClient}) : _minio = minioClient;

  final Minio? _minio;
  static final _uuid = Uuid();

  static const int maxImages = 5;
  static const int maxImageBytes = 5 * 1024 * 1024;
  static const _categories = {
    'plumbing',
    'electrical',
    'furniture',
    'cleanliness',
    'internet',
    'safety',
    'other',
  };
  static const _statuses = {'submitted', 'in_progress', 'resolved'};

  /// Returns the MinIO client, creating one from environment if not injected.
  Minio get _minioClient {
    if (_minio != null) return _minio!;
    return Minio(
      endPoint: Platform.environment['MINIO_ENDPOINT'] ?? 'localhost',
      port: int.parse(Platform.environment['MINIO_PORT'] ?? '9000'),
      useSSL: false,
      accessKey: Platform.environment['MINIO_ACCESS_KEY'] ?? 'mykiz_minio',
      secretKey:
          Platform.environment['MINIO_SECRET_KEY'] ?? 'mykiz_minio_secret',
    );
  }

  String get _bucket => Platform.environment['MINIO_BUCKET'] ?? 'mykiz-uploads';

  // Qualified with alias `c` (complaints) so read queries can JOIN `users`
  // without column-name ambiguity (both tables have id/created_at).
  static const _selectColumns =
      'c.id, c.student_id, c.description, c.location, c.category, '
      'c.resolution_note, c.status, c.created_at, c.updated_at';

  // Appended to read queries to enrich rows with student identity.
  static const _joinStudent =
      'JOIN users u ON u.id = c.student_id';
  static const _studentColumns = 'u.name, u.identifier';

  // ---------------------------------------------------------------------------
  // Validation helpers
  // ---------------------------------------------------------------------------

  void _validateText(String description, String location) {
    if (description.isEmpty || description.length > 1000) {
      throw const ComplaintException(
        code: 'VALIDATION_ERROR',
        message: 'Description must be between 1 and 1000 characters.',
      );
    }
    if (location.isEmpty || location.length > 200) {
      throw const ComplaintException(
        code: 'VALIDATION_ERROR',
        message: 'Location must be between 1 and 200 characters.',
      );
    }
  }

  void _validateCategory(String category) {
    if (!_categories.contains(category)) {
      throw const ComplaintException(
        code: 'VALIDATION_ERROR',
        message: 'Invalid category.',
      );
    }
  }

  void _validateImage(Uint8List bytes, String mime) {
    if (bytes.length > maxImageBytes) {
      throw const ComplaintException(
        code: 'FILE_TOO_LARGE',
        message: 'Each image must not exceed 5 MB.',
      );
    }
    if (!['image/jpeg', 'image/png'].contains(mime.toLowerCase())) {
      throw const ComplaintException(
        code: 'INVALID_FILE_TYPE',
        message: 'Images must be JPEG or PNG.',
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Submit
  // ---------------------------------------------------------------------------

  /// Submits a new complaint with an optional set of images (0–5).
  ///
  /// Validates text, category, and each image before any write. Uploads images
  /// to MinIO, records their keys in `complaint_images`, and writes a `created`
  /// audit event. Initial status is `submitted`.
  Future<Complaint> submit({
    required String description,
    required String location,
    required String studentId,
    String category = 'other',
    List<ComplaintImage> images = const [],
  }) async {
    _validateText(description, location);
    _validateCategory(category);
    if (images.length > maxImages) {
      throw const ComplaintException(
        code: 'TOO_MANY_IMAGES',
        message: 'A complaint may have at most 5 images.',
      );
    }
    for (final img in images) {
      _validateImage(img.bytes, img.mime);
    }

    final id = _uuid.v4();
    final now = DateTime.now().toUtc();

    await Database.query(
      'INSERT INTO complaints (id, student_id, description, location, '
      'category, status, created_at, updated_at) '
      'VALUES (@id, @studentId, @description, @location, @category, @status, '
      '@createdAt, @updatedAt)',
      parameters: {
        'id': id,
        'studentId': studentId,
        'description': description,
        'location': location,
        'category': category,
        'status': 'submitted',
        'createdAt': now,
        'updatedAt': now,
      },
    );

    final keys = await _uploadImages(id, images, startPosition: 0);
    await _writeEvent(
      complaintId: id,
      actorId: studentId,
      actorRole: 'student',
      eventType: 'created',
    );

    return Complaint(
      id: id,
      studentId: studentId,
      description: description,
      location: location,
      imageKeys: keys,
      category: category,
      status: 'submitted',
      createdAt: now,
      updatedAt: now,
    );
  }

  // ---------------------------------------------------------------------------
  // Update (student edit while awaiting review)
  // ---------------------------------------------------------------------------

  /// Edits a complaint's content. Permitted only for the owning student and
  /// only while the complaint's status is `submitted`.
  ///
  /// Any provided text/category is validated. Images in [removeKeys] are
  /// removed; images in [addImages] are appended, keeping the net count ≤ 5.
  /// Writes an `updated` audit event.
  Future<Complaint> update(
    String id, {
    required String requesterId,
    String? description,
    String? location,
    String? category,
    List<ComplaintImage> addImages = const [],
    List<String> removeKeys = const [],
  }) async {
    final rows = await Database.query(
      'SELECT student_id, status, description, location FROM complaints '
      'WHERE id = @id',
      parameters: {'id': id},
    );
    if (rows.isEmpty) {
      throw const ComplaintException(
        code: 'NOT_FOUND',
        message: 'Complaint not found.',
        statusCode: 404,
      );
    }
    final ownerId = rows.first[0] as String;
    final status = rows.first[1] as String;
    if (ownerId != requesterId) {
      throw const ComplaintException(
        code: 'FORBIDDEN',
        message: 'You can only edit your own complaints.',
        statusCode: 403,
      );
    }
    if (status != 'submitted') {
      throw const ComplaintException(
        code: 'FORBIDDEN',
        message: 'Only complaints awaiting review can be edited.',
        statusCode: 403,
      );
    }

    final newDesc = description ?? rows.first[2] as String;
    final newLoc = location ?? rows.first[3] as String;
    if (description != null || location != null) {
      _validateText(newDesc, newLoc);
    }
    if (category != null) {
      _validateCategory(category);
    }

    final existing = await _imageKeysFor(id);
    final remaining = existing.where((k) => !removeKeys.contains(k)).toList();
    if (remaining.length + addImages.length > maxImages) {
      throw const ComplaintException(
        code: 'TOO_MANY_IMAGES',
        message: 'A complaint may have at most 5 images.',
      );
    }
    for (final img in addImages) {
      _validateImage(img.bytes, img.mime);
    }

    final now = DateTime.now().toUtc();
    await Database.query(
      'UPDATE complaints SET description = @d, location = @l, '
      'category = COALESCE(@c, category), updated_at = @now WHERE id = @id',
      parameters: {
        'id': id,
        'd': newDesc,
        'l': newLoc,
        'c': category,
        'now': now,
      },
    );

    // Remove images (DB is authoritative; MinIO delete is best-effort).
    for (final key in removeKeys) {
      await Database.query(
        'DELETE FROM complaint_images WHERE complaint_id = @id '
        'AND object_key = @k',
        parameters: {'id': id, 'k': key},
      );
      try {
        await _minioClient.removeObject(_bucket, key);
      } catch (_) {}
    }
    await _repackPositions(id);
    final startPos = (await _imageKeysFor(id)).length;
    await _uploadImages(id, addImages, startPosition: startPos);

    await _writeEvent(
      complaintId: id,
      actorId: requesterId,
      actorRole: 'student',
      eventType: 'updated',
    );
    return getById(id, requesterId: requesterId, requesterRole: 'student');
  }

  // ---------------------------------------------------------------------------
  // Retrieval
  // ---------------------------------------------------------------------------

  /// Retrieves a complaint by ID with ownership scoping.
  ///
  /// Students may only see their own complaints (404 otherwise); admins see all.
  Future<Complaint> getById(
    String id, {
    required String requesterId,
    required String requesterRole,
  }) async {
    final result = await Database.query(
      'SELECT $_selectColumns, $_studentColumns FROM complaints c '
      '$_joinStudent WHERE c.id = @id',
      parameters: {'id': id},
    );
    if (result.isEmpty) {
      throw const ComplaintException(
        code: 'NOT_FOUND',
        message: 'Complaint not found.',
        statusCode: 404,
      );
    }
    final complaint = await _rowToComplaint(result.first);
    if (requesterRole == 'student' && complaint.studentId != requesterId) {
      throw const ComplaintException(
        code: 'NOT_FOUND',
        message: 'Complaint not found.',
        statusCode: 404,
      );
    }
    return complaint;
  }

  /// Lists complaints with pagination, role scoping, and optional filters.
  ///
  /// - [status]: exact status filter.
  /// - [q]: case-insensitive search over description and location.
  /// - [hasImage]: when set, restricts to complaints with/without images.
  /// - [sort]: `newest` (default), `oldest`, or `status`.
  Future<PaginatedComplaints> list({
    int page = 1,
    int limit = 20,
    required String requesterId,
    required String requesterRole,
    String? status,
    String? q,
    bool? hasImage,
    String sort = 'newest',
  }) async {
    final conds = <String>[];
    final params = <String, dynamic>{};

    if (requesterRole == 'student') {
      conds.add('student_id = @requesterId');
      params['requesterId'] = requesterId;
    }
    if (status != null && _statuses.contains(status)) {
      conds.add('status = @status');
      params['status'] = status;
    }
    if (q != null && q.trim().isNotEmpty) {
      conds.add('(description ILIKE @q OR location ILIKE @q)');
      params['q'] = '%${q.trim()}%';
    }
    if (hasImage == true) {
      conds.add('EXISTS (SELECT 1 FROM complaint_images ci '
          'WHERE ci.complaint_id = c.id)');
    } else if (hasImage == false) {
      conds.add('NOT EXISTS (SELECT 1 FROM complaint_images ci '
          'WHERE ci.complaint_id = c.id)');
    }

    final where = conds.isEmpty ? '' : 'WHERE ${conds.join(' AND ')}';
    final order = switch (sort) {
      'oldest' => 'c.created_at ASC',
      'status' => "CASE c.status WHEN 'submitted' THEN 0 "
          "WHEN 'in_progress' THEN 1 ELSE 2 END ASC, c.created_at DESC",
      _ => 'c.created_at DESC',
    };

    final countResult = await Database.query(
      'SELECT COUNT(*) FROM complaints c $where',
      parameters: params,
    );
    final totalItems = countResult.first[0] as int;
    final totalPages = (totalItems / limit).ceil();
    final offset = (page - 1) * limit;

    final queryParams = Map<String, dynamic>.from(params)
      ..['limit'] = limit
      ..['offset'] = offset;

    final result = await Database.query(
      'SELECT $_selectColumns, $_studentColumns FROM complaints c '
      '$_joinStudent $where ORDER BY $order LIMIT @limit OFFSET @offset',
      parameters: queryParams,
    );

    final complaints = [for (final r in result) await _rowToComplaint(r)];

    return PaginatedComplaints(
      complaints: complaints,
      meta: PaginationMeta(
        currentPage: page,
        limit: limit,
        totalItems: totalItems,
        totalPages: totalPages == 0 ? 1 : totalPages,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Status transitions
  // ---------------------------------------------------------------------------

  /// Changes a complaint's status one adjacent step in either direction
  /// (`submitted ↔ in_progress ↔ resolved`). Admin-only (enforced at route).
  ///
  /// When moving to `resolved`, an optional [resolutionNote] is persisted.
  /// Writes a `status_changed` audit event.
  Future<Complaint> changeStatus(
    String id, {
    required String newStatus,
    required String actorId,
    String? resolutionNote,
  }) async {
    final rows = await Database.query(
      'SELECT status FROM complaints WHERE id = @id',
      parameters: {'id': id},
    );
    if (rows.isEmpty) {
      throw const ComplaintException(
        code: 'NOT_FOUND',
        message: 'Complaint not found.',
        statusCode: 404,
      );
    }
    final current = _parseStatus(rows.first[0] as String);
    final target = _parseStatus(newStatus);
    if (current == null || target == null) {
      throw const ComplaintException(
        code: 'INVALID_TRANSITION',
        message: 'Invalid status value.',
      );
    }
    if (!current.isAdjacentTo(target)) {
      throw ComplaintException(
        code: 'INVALID_TRANSITION',
        message: 'Cannot move from "${_toWire(current)}" '
            'to "${_toWire(target)}".',
      );
    }

    final now = DateTime.now().toUtc();
    final resolving = target == ComplaintStatus.resolved;
    final note = resolving ? resolutionNote : null;
    await Database.query(
      'UPDATE complaints SET status = @s, '
      'resolution_note = CASE WHEN @setNote THEN @note ELSE resolution_note '
      'END, updated_at = @now WHERE id = @id',
      parameters: {
        'id': id,
        's': newStatus,
        'now': now,
        'setNote': resolving,
        'note': note,
      },
    );
    await _writeEvent(
      complaintId: id,
      actorId: actorId,
      actorRole: 'admin',
      eventType: 'status_changed',
      fromStatus: _toWire(current),
      toStatus: newStatus,
      note: note,
    );
    return getById(id, requesterId: actorId, requesterRole: 'admin');
  }

  // ---------------------------------------------------------------------------
  // Audit trail
  // ---------------------------------------------------------------------------

  /// Returns the audit trail for a complaint, oldest first.
  Future<List<ComplaintEvent>> listEvents(String complaintId) async {
    final rows = await Database.query(
      'SELECT id, complaint_id, actor_id, actor_role, event_type, '
      'from_status, to_status, note, created_at FROM complaint_events '
      'WHERE complaint_id = @id ORDER BY created_at ASC',
      parameters: {'id': complaintId},
    );
    return [
      for (final r in rows)
        ComplaintEvent(
          id: r[0] as String,
          complaintId: r[1] as String,
          actorId: r[2] as String,
          actorRole: r[3] as String,
          eventType: r[4] as String,
          fromStatus: r[5] as String?,
          toStatus: r[6] as String?,
          note: r[7] as String?,
          createdAt: r[8] as DateTime,
        ),
    ];
  }

  /// Rejects any attempt to delete a complaint. Always throws FORBIDDEN (403).
  Never rejectDeletion() {
    throw const ComplaintException(
      code: 'FORBIDDEN',
      message: 'Complaints cannot be deleted.',
      statusCode: 403,
    );
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  /// Uploads [images] to MinIO and records rows starting at [startPosition].
  /// Returns the created object keys in order.
  Future<List<String>> _uploadImages(
    String complaintId,
    List<ComplaintImage> images, {
    required int startPosition,
  }) async {
    final keys = <String>[];
    for (var i = 0; i < images.length; i++) {
      final img = images[i];
      final ext = img.mime.toLowerCase() == 'image/png' ? 'png' : 'jpg';
      final key = 'complaints/${_uuid.v4()}.$ext';
      await _minioClient.putObject(
        _bucket,
        key,
        Stream.value(img.bytes),
        size: img.bytes.length,
        metadata: {'Content-Type': img.mime},
      );
      await Database.query(
        'INSERT INTO complaint_images (complaint_id, object_key, position) '
        'VALUES (@cid, @key, @pos)',
        parameters: {'cid': complaintId, 'key': key, 'pos': startPosition + i},
      );
      keys.add(key);
    }
    return keys;
  }

  Future<List<String>> _imageKeysFor(String complaintId) async {
    final rows = await Database.query(
      'SELECT object_key FROM complaint_images WHERE complaint_id = @cid '
      'ORDER BY position ASC',
      parameters: {'cid': complaintId},
    );
    return rows.map((r) => r[0] as String).toList();
  }

  /// Re-numbers a complaint's image positions to be contiguous from 0,
  /// preserving current order (used after removals).
  Future<void> _repackPositions(String complaintId) async {
    final rows = await Database.query(
      'SELECT id FROM complaint_images WHERE complaint_id = @cid '
      'ORDER BY position ASC',
      parameters: {'cid': complaintId},
    );
    for (var i = 0; i < rows.length; i++) {
      await Database.query(
        'UPDATE complaint_images SET position = @p WHERE id = @rid',
        parameters: {'p': i, 'rid': rows[i][0] as String},
      );
    }
  }

  Future<void> _writeEvent({
    required String complaintId,
    required String actorId,
    required String actorRole,
    required String eventType,
    String? fromStatus,
    String? toStatus,
    String? note,
  }) async {
    await Database.query(
      'INSERT INTO complaint_events (id, complaint_id, actor_id, actor_role, '
      'event_type, from_status, to_status, note, created_at) '
      'VALUES (@id, @cid, @aid, @role, @type, @from, @to, @note, @now)',
      parameters: {
        'id': _uuid.v4(),
        'cid': complaintId,
        'aid': actorId,
        'role': actorRole,
        'type': eventType,
        'from': fromStatus,
        'to': toStatus,
        'note': note,
        'now': DateTime.now().toUtc(),
      },
    );
  }

  /// Converts a database row (using [_selectColumns] order) to a [Complaint],
  /// hydrating its ordered image keys.
  Future<Complaint> _rowToComplaint(dynamic row) async {
    final id = row[0] as String;
    // Read queries append student name + matric (see _studentColumns); other
    // callers pass rows without them.
    final hasStudent = row.length > 9;
    return Complaint(
      id: id,
      studentId: row[1] as String,
      description: row[2] as String,
      location: row[3] as String,
      category: row[4] as String,
      resolutionNote: row[5] as String?,
      status: row[6] as String,
      imageKeys: await _imageKeysFor(id),
      createdAt: row[7] as DateTime,
      updatedAt: row[8] as DateTime,
      studentName: hasStudent ? row[9] as String? : null,
      studentMatric: hasStudent ? row[10] as String? : null,
    );
  }

  /// Parses a wire status string to [ComplaintStatus], or null if invalid.
  ComplaintStatus? _parseStatus(String status) {
    switch (status) {
      case 'submitted':
        return ComplaintStatus.submitted;
      case 'in_progress':
        return ComplaintStatus.inProgress;
      case 'resolved':
        return ComplaintStatus.resolved;
      default:
        return null;
    }
  }

  /// Maps a [ComplaintStatus] to its wire form.
  String _toWire(ComplaintStatus status) => switch (status) {
        ComplaintStatus.submitted => 'submitted',
        ComplaintStatus.inProgress => 'in_progress',
        ComplaintStatus.resolved => 'resolved',
      };
}
