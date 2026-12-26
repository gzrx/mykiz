import 'dart:convert';

/// A single part parsed from a multipart/form-data body.
class MultipartPart {
  MultipartPart({required this.headers, required this.body});
  final Map<String, String> headers;
  final List<int> body;
}

/// Parses multipart/form-data [bodyBytes] using the given [boundary].
List<MultipartPart> parseMultipart(List<int> bodyBytes, String boundary) {
  final parts = <MultipartPart>[];
  final boundaryBytes = utf8.encode('--$boundary');
  final endBoundaryBytes = utf8.encode('--$boundary--');

  // Find all boundary positions.
  final positions = <int>[];
  for (var i = 0; i <= bodyBytes.length - boundaryBytes.length; i++) {
    var match = true;
    for (var j = 0; j < boundaryBytes.length; j++) {
      if (bodyBytes[i + j] != boundaryBytes[j]) {
        match = false;
        break;
      }
    }
    if (match) positions.add(i);
  }

  // Parse each part between boundaries.
  for (var i = 0; i < positions.length - 1; i++) {
    final start = positions[i] + boundaryBytes.length;
    final end = positions[i + 1];

    // Skip the CRLF after the boundary.
    var partStart = start;
    if (partStart < bodyBytes.length && bodyBytes[partStart] == 13) partStart++;
    if (partStart < bodyBytes.length && bodyBytes[partStart] == 10) partStart++;

    final partBytes = bodyBytes.sublist(partStart, end);
    if (_startsWith(bodyBytes, start, endBoundaryBytes)) continue;

    // Split headers from body (separated by double CRLF).
    final headerEnd = _findDoubleCrlf(partBytes);
    if (headerEnd == -1) continue;

    final headerBytes = partBytes.sublist(0, headerEnd);
    final bodyStart = headerEnd + 4; // Skip \r\n\r\n
    var bodyEnd = partBytes.length;

    // Remove the trailing CRLF before the next boundary.
    if (bodyEnd >= 2 &&
        partBytes[bodyEnd - 2] == 13 &&
        partBytes[bodyEnd - 1] == 10) {
      bodyEnd -= 2;
    }
    final bodyData = partBytes.sublist(bodyStart, bodyEnd);

    // Parse headers.
    final headerStr = utf8.decode(headerBytes);
    final headers = <String, String>{};
    for (final line in headerStr.split('\r\n')) {
      final colonIndex = line.indexOf(':');
      if (colonIndex > 0) {
        headers[line.substring(0, colonIndex).trim().toLowerCase()] =
            line.substring(colonIndex + 1).trim();
      }
    }
    parts.add(MultipartPart(headers: headers, body: bodyData));
  }
  return parts;
}

/// Extracts the `name="..."` field from a Content-Disposition header value.
String? multipartFieldName(String contentDisposition) {
  return RegExp(r'name="([^"]*)"').firstMatch(contentDisposition)?.group(1);
}

bool _startsWith(List<int> bytes, int position, List<int> prefix) {
  if (position + prefix.length > bytes.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    if (bytes[position + i] != prefix[i]) return false;
  }
  return true;
}

int _findDoubleCrlf(List<int> bytes) {
  for (var i = 0; i < bytes.length - 3; i++) {
    if (bytes[i] == 13 &&
        bytes[i + 1] == 10 &&
        bytes[i + 2] == 13 &&
        bytes[i + 3] == 10) {
      return i;
    }
  }
  return -1;
}
