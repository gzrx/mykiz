import 'dart:convert';
import 'dart:typed_data';

import 'package:dart_frog/dart_frog.dart';
import 'package:http_parser/http_parser.dart';
import 'package:shared_core/shared_core.dart';

import '../services/announcement_service.dart';
import 'multipart_helpers.dart';
import 'request_helpers.dart';

/// Serializes an [Announcement] into the standard response map.
Map<String, dynamic> announcementJson(Announcement a) => {
      'id': a.id,
      'title': a.title,
      'body': a.body,
      'authorId': a.authorId,
      'imageKeys': a.imageKeys,
      'createdAt': a.createdAt.toIso8601String(),
      'updatedAt': a.updatedAt.toIso8601String(),
    };

/// Parsed announcement request payload (text fields + optional image manifest).
class ParsedAnnouncement {
  ParsedAnnouncement({this.title, this.body, this.slots});

  final String? title;
  final String? body;

  /// Ordered image manifest when `imageOrder` was present; null otherwise.
  final List<AnnouncementImageSlot>? slots;

  /// New-image list for create (order = manifest order, existing skipped).
  List<({Uint8List bytes, String mimeType})> get newImages {
    final s = slots;
    if (s == null) return const [];
    return [
      for (final slot in s)
        if (!slot.isExisting)
          (bytes: slot.bytes!, mimeType: slot.mimeType!),
    ];
  }
}

/// Parses an announcement create/update request.
///
/// Supports `multipart/form-data` (text fields `title`/`body`, an `imageOrder`
/// JSON manifest, and `image_<N>` file parts) and falls back to JSON for
/// text-only requests.
Future<ParsedAnnouncement> parseAnnouncementBody(
  RequestContext context,
) async {
  final contentType = context.request.headers['content-type'] ?? '';

  if (!contentType.contains('multipart/form-data')) {
    final body = await parseJsonBody(context);
    return ParsedAnnouncement(
      title: body['title'] as String?,
      body: body['body'] as String?,
    );
  }

  final boundary = MediaType.parse(contentType).parameters['boundary'];
  if (boundary == null) {
    return ParsedAnnouncement();
  }

  final chunks = <List<int>>[];
  await for (final chunk in context.request.bytes()) {
    chunks.add(chunk);
  }
  final bodyBytes = chunks.fold<List<int>>([], (p, c) => p..addAll(c));
  final parts = parseMultipart(bodyBytes, boundary);

  String? title;
  String? body;
  String? imageOrder;
  final files = <String, ({Uint8List bytes, String mimeType})>{};

  for (final part in parts) {
    final name = multipartFieldName(part.headers['content-disposition'] ?? '');
    if (name == null) continue;
    if (name == 'title') {
      title = utf8.decode(part.body);
    } else if (name == 'body') {
      body = utf8.decode(part.body);
    } else if (name == 'imageOrder') {
      imageOrder = utf8.decode(part.body);
    } else if (name.startsWith('image_')) {
      files[name] = (
        bytes: Uint8List.fromList(part.body),
        mimeType: part.headers['content-type'] ?? 'application/octet-stream',
      );
    }
  }

  List<AnnouncementImageSlot>? slots;
  if (imageOrder != null && imageOrder.isNotEmpty) {
    final tokens = (jsonDecode(imageOrder) as List).cast<String>();
    slots = [
      for (final token in tokens)
        if (token.startsWith('existing:'))
          AnnouncementImageSlot.existing(token.substring('existing:'.length))
        else if (token.startsWith('new:'))
          _slotForNew(files, token.substring('new:'.length)),
    ];
  }

  return ParsedAnnouncement(title: title, body: body, slots: slots);
}

AnnouncementImageSlot _slotForNew(
  Map<String, ({Uint8List bytes, String mimeType})> files,
  String index,
) {
  final file = files['image_$index'];
  if (file == null) {
    throw ValidationException(
      code: 'VALIDATION_ERROR',
      message: 'Missing image part image_$index.',
    );
  }
  return AnnouncementImageSlot.newFile(
    bytes: file.bytes,
    mimeType: file.mimeType,
  );
}
