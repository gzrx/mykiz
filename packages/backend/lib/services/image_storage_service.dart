import 'dart:io';
import 'dart:typed_data';

import 'package:minio_new/minio.dart';
import 'package:uuid/uuid.dart';

/// Uploads standalone images (e.g. student profile photos) to object storage
/// and returns their key. Keys are served by GET /api/v1/images/:key.
///
/// Reuses the same MinIO bucket as complaint/announcement images.
class ImageStorageService {
  ImageStorageService({Minio? minio}) : _minio = minio;

  final Minio? _minio;
  static const _uuid = Uuid();

  static const int maxImageBytes = 5 * 1024 * 1024; // 5 MB

  Minio get _client {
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

  /// Validates and uploads an image under [prefix], returning its object key.
  /// Throws [ImageStorageException] for oversized or non-JPEG/PNG input.
  Future<String> upload(
    Uint8List bytes,
    String mime, {
    String prefix = 'profiles',
  }) async {
    if (bytes.length > maxImageBytes) {
      throw const ImageStorageException(
        code: 'FILE_TOO_LARGE',
        message: 'Image must not exceed 5 MB.',
      );
    }
    final normalized = mime.toLowerCase();
    if (normalized != 'image/jpeg' && normalized != 'image/png') {
      throw const ImageStorageException(
        code: 'INVALID_FILE_TYPE',
        message: 'Image must be JPEG or PNG.',
      );
    }
    final ext = normalized == 'image/png' ? 'png' : 'jpg';
    final key = '$prefix/${_uuid.v4()}.$ext';
    await _client.putObject(
      _bucket,
      key,
      Stream.value(bytes),
      size: bytes.length,
      metadata: {'Content-Type': mime},
    );
    return key;
  }
}

/// Error thrown when image validation or upload fails.
class ImageStorageException implements Exception {
  const ImageStorageException({required this.code, required this.message});
  final String code;
  final String message;
}
