import 'dart:io';
import 'dart:typed_data';

import 'package:minio_new/minio.dart';
import 'package:shared_core/shared_core.dart';
import 'package:uuid/uuid.dart';

import 'database.dart';

/// A slot in an ordered announcement image manifest: either an existing
/// object key to keep, or a new file to upload.
class AnnouncementImageSlot {
  const AnnouncementImageSlot.existing(String key)
      : existingKey = key,
        bytes = null,
        mimeType = null;
  const AnnouncementImageSlot.newFile({
    required Uint8List this.bytes,
    required String this.mimeType,
  }) : existingKey = null;

  final String? existingKey;
  final Uint8List? bytes;
  final String? mimeType;

  bool get isExisting => existingKey != null;
}

/// Exception thrown when an announcement is not found or has been soft-deleted.
class NotFoundException implements Exception {
  const NotFoundException({
    required this.code,
    required this.message,
  });

  final String code;
  final String message;
}

/// Exception thrown when input validation fails.
class ValidationException implements Exception {
  const ValidationException({
    required this.code,
    required this.message,
  });

  final String code;
  final String message;
}

/// Service responsible for creating, reading, updating, and soft-deleting
/// announcements.
///
/// All body content is stored as plain text with no markup interpretation.
class AnnouncementService {
  AnnouncementService({Minio? minioClient}) : _minio = minioClient;

  final Minio? _minio;
  static final _uuid = Uuid();
  static const _maxImages = 10;
  static const _maxImageBytes = 5 * 1024 * 1024;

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

  /// Validates one image (size + MIME) and returns its file extension.
  ///
  /// Throws [ValidationException] on oversized or unsupported files.
  String _validateImage(Uint8List bytes, String mimeType) {
    if (bytes.length > _maxImageBytes) {
      throw const ValidationException(
        code: 'FILE_TOO_LARGE',
        message: 'Image must not exceed 5 MB.',
      );
    }
    final mime = mimeType.toLowerCase();
    if (mime != 'image/jpeg' && mime != 'image/png') {
      throw const ValidationException(
        code: 'INVALID_FILE_TYPE',
        message: 'Image must be JPEG or PNG format.',
      );
    }
    return mime == 'image/png' ? 'png' : 'jpg';
  }

  /// Uploads [bytes] to MinIO and returns the generated object key.
  Future<String> _uploadImage(Uint8List bytes, String mimeType) async {
    final ext = _validateImage(bytes, mimeType);
    final key = 'announcements/${_uuid.v4()}.$ext';
    await _minioClient.putObject(
      _bucket,
      key,
      Stream.value(bytes),
      size: bytes.length,
      metadata: {'Content-Type': mimeType},
    );
    return key;
  }

  /// Returns the ordered object keys for an announcement.
  Future<List<String>> _imageKeysFor(String announcementId) async {
    final rows = await Database.query(
      'SELECT object_key FROM announcement_images '
      'WHERE announcement_id = @id ORDER BY position ASC',
      parameters: {'id': announcementId},
    );
    return rows.map((r) => r[0] as String).toList();
  }

  /// Creates a new announcement.
  ///
  /// Validates that [title] is between 1 and 200 characters and [body] is
  /// between 1 and 5000 characters. Optionally attaches up to 10 [images]
  /// (each ≤ 5 MB, JPEG/PNG). Throws [ValidationException] if validation fails.
  ///
  /// Returns the created [Announcement] with a generated UUID and server-set
  /// timestamps.
  Future<Announcement> create({
    required String title,
    required String body,
    required String authorId,
    List<({Uint8List bytes, String mimeType})> images = const [],
  }) async {
    _validateTitle(title);
    _validateBody(body);
    if (images.length > _maxImages) {
      throw const ValidationException(
        code: 'VALIDATION_ERROR',
        message: 'An announcement may have at most 10 images.',
      );
    }
    // Validate every image up front so an invalid file fails fast, before
    // any row is inserted or object uploaded.
    for (final image in images) {
      _validateImage(image.bytes, image.mimeType);
    }

    final result = await Database.query(
      'INSERT INTO announcements (title, body, author_id) '
      'VALUES (@title, @body, @authorId) '
      'RETURNING id, title, body, author_id, is_deleted, created_at, updated_at',
      parameters: {
        'title': title,
        'body': body,
        'authorId': authorId,
      },
    );
    final id = result.first[0] as String;

    final keys = <String>[];
    for (var i = 0; i < images.length; i++) {
      final key = await _uploadImage(images[i].bytes, images[i].mimeType);
      await Database.query(
        'INSERT INTO announcement_images '
        '(announcement_id, object_key, position) '
        'VALUES (@aid, @key, @pos)',
        parameters: {'aid': id, 'key': key, 'pos': i},
      );
      keys.add(key);
    }

    return _rowToAnnouncement(result.first, imageKeys: keys);
  }

  /// Retrieves an announcement by its UUID.
  ///
  /// Throws [NotFoundException] if the announcement does not exist or has been
  /// soft-deleted.
  Future<Announcement> getById(String id) async {
    final result = await Database.query(
      'SELECT id, title, body, author_id, is_deleted, created_at, updated_at '
      'FROM announcements '
      'WHERE id = @id AND is_deleted = false',
      parameters: {'id': id},
    );

    if (result.isEmpty) {
      throw const NotFoundException(
        code: 'NOT_FOUND',
        message: 'Announcement not found.',
      );
    }

    final keys = await _imageKeysFor(id);
    return _rowToAnnouncement(result.first, imageKeys: keys);
  }

  /// Lists announcements with pagination, excluding soft-deleted records.
  ///
  /// Returns announcements ordered by createdAt descending.
  /// Defaults to page 1 and limit 20. Maximum limit is 100.
  ///
  /// Returns a record containing the list of announcements and pagination
  /// metadata.
  Future<({List<Announcement> items, PaginationMeta meta})> list({
    int page = 1,
    int limit = 20,
  }) async {
    // Clamp limit to max 100
    if (limit > 100) {
      limit = 100;
    }

    final offset = (page - 1) * limit;

    // Get total count of non-deleted announcements
    final countResult = await Database.query(
      'SELECT COUNT(*) FROM announcements WHERE is_deleted = false',
    );
    final totalItems = countResult.first[0] as int;

    // Get paginated results
    final result = await Database.query(
      'SELECT id, title, body, author_id, is_deleted, created_at, updated_at '
      'FROM announcements '
      'WHERE is_deleted = false '
      'ORDER BY created_at DESC '
      'LIMIT @limit OFFSET @offset',
      parameters: {
        'limit': limit,
        'offset': offset,
      },
    );

    final items = <Announcement>[];
    for (final row in result) {
      final keys = await _imageKeysFor(row[0] as String);
      items.add(_rowToAnnouncement(row, imageKeys: keys));
    }

    final totalPages = totalItems == 0 ? 1 : (totalItems / limit).ceil();

    final meta = PaginationMeta(
      currentPage: page,
      limit: limit,
      totalItems: totalItems,
      totalPages: totalPages,
    );

    return (items: items, meta: meta);
  }

  /// Updates an existing announcement with partial update support.
  ///
  /// At least one of [title], [body], or [images] must be provided. Text
  /// validation matches creation. Only provided text fields are updated; the
  /// updatedAt timestamp is always refreshed.
  ///
  /// When [images] is null, the attached images are left untouched. When it is
  /// non-null, it becomes the exact ordered set of images: existing slots are
  /// kept, new slots are uploaded, and any previously-attached objects no
  /// longer referenced are deleted from MinIO.
  ///
  /// Throws [NotFoundException] if the announcement does not exist or has been
  /// soft-deleted.
  /// Throws [ValidationException] if validation fails.
  Future<Announcement> update(
    String id, {
    String? title,
    String? body,
    List<AnnouncementImageSlot>? images,
  }) async {
    if (title == null && body == null && images == null) {
      throw const ValidationException(
        code: 'VALIDATION_ERROR',
        message: 'At least one field (title, body, or images) must be provided.',
      );
    }

    if (title != null) {
      _validateTitle(title);
    }
    if (body != null) {
      _validateBody(body);
    }
    if (images != null) {
      if (images.length > _maxImages) {
        throw const ValidationException(
          code: 'VALIDATION_ERROR',
          message: 'An announcement may have at most 10 images.',
        );
      }
      // Validate new files up front so an invalid file fails fast.
      for (final slot in images) {
        if (!slot.isExisting) {
          _validateImage(slot.bytes!, slot.mimeType!);
        }
      }
    }

    // Check if announcement exists and is not soft-deleted
    final existing = await Database.query(
      'SELECT id FROM announcements WHERE id = @id AND is_deleted = false',
      parameters: {'id': id},
    );

    if (existing.isEmpty) {
      throw const NotFoundException(
        code: 'NOT_FOUND',
        message: 'Announcement not found.',
      );
    }

    // Update text fields (always refresh updated_at).
    final setClauses = <String>[];
    final parameters = <String, dynamic>{'id': id};

    if (title != null) {
      setClauses.add('title = @title');
      parameters['title'] = title;
    }
    if (body != null) {
      setClauses.add('body = @body');
      parameters['body'] = body;
    }
    setClauses.add('updated_at = NOW()');

    final result = await Database.query(
      'UPDATE announcements SET ${setClauses.join(', ')} '
      'WHERE id = @id AND is_deleted = false '
      'RETURNING id, title, body, author_id, is_deleted, created_at, updated_at',
      parameters: parameters,
    );

    // Reconcile images if a manifest was provided.
    if (images != null) {
      final current = await _imageKeysFor(id);

      // Resolve the final ordered key list (uploading new files).
      final finalKeys = <String>[];
      for (final slot in images) {
        if (slot.isExisting) {
          finalKeys.add(slot.existingKey!);
        } else {
          finalKeys.add(await _uploadImage(slot.bytes!, slot.mimeType!));
        }
      }

      // Delete removed objects from MinIO (best-effort).
      final kept = finalKeys.toSet();
      for (final key in current) {
        if (!kept.contains(key)) {
          try {
            await _minioClient.removeObject(_bucket, key);
          } catch (_) {
            // Ignore cleanup failures; the row is already gone.
          }
        }
      }

      // Rewrite image rows in order.
      await Database.query(
        'DELETE FROM announcement_images WHERE announcement_id = @id',
        parameters: {'id': id},
      );
      for (var i = 0; i < finalKeys.length; i++) {
        await Database.query(
          'INSERT INTO announcement_images '
          '(announcement_id, object_key, position) '
          'VALUES (@aid, @key, @pos)',
          parameters: {'aid': id, 'key': finalKeys[i], 'pos': i},
        );
      }
      return _rowToAnnouncement(result.first, imageKeys: finalKeys);
    }

    final keys = await _imageKeysFor(id);
    return _rowToAnnouncement(result.first, imageKeys: keys);
  }

  /// Soft-deletes an announcement by setting is_deleted to true.
  ///
  /// Throws [NotFoundException] if the announcement does not exist or has
  /// already been soft-deleted.
  Future<void> softDelete(String id) async {
    final result = await Database.query(
      'UPDATE announcements SET is_deleted = true, updated_at = NOW() '
      'WHERE id = @id AND is_deleted = false '
      'RETURNING id',
      parameters: {'id': id},
    );

    if (result.isEmpty) {
      throw const NotFoundException(
        code: 'NOT_FOUND',
        message: 'Announcement not found.',
      );
    }
  }

  /// Validates the title field.
  void _validateTitle(String title) {
    if (title.isEmpty || title.length > 200) {
      throw const ValidationException(
        code: 'VALIDATION_ERROR',
        message: 'Title must be between 1 and 200 characters.',
      );
    }
  }

  /// Validates the body field.
  void _validateBody(String body) {
    if (body.isEmpty || body.length > 5000) {
      throw const ValidationException(
        code: 'VALIDATION_ERROR',
        message: 'Body must be between 1 and 5000 characters.',
      );
    }
  }

  /// Converts a database row to an [Announcement] model.
  Announcement _rowToAnnouncement(
    dynamic row, {
    List<String> imageKeys = const [],
  }) {
    return Announcement(
      id: row[0] as String,
      title: row[1] as String,
      body: row[2] as String,
      authorId: row[3] as String,
      imageKeys: imageKeys,
      createdAt: row[5] as DateTime,
      updatedAt: row[6] as DateTime,
    );
  }
}
