import 'dart:convert';

import 'package:backend/helpers/multipart_helpers.dart';
import 'package:test/test.dart';

void main() {
  test('parses a text field and a file field', () {
    const boundary = 'X';
    final body = utf8.encode(
      '--X\r\n'
      'Content-Disposition: form-data; name="title"\r\n\r\n'
      'Hello\r\n'
      '--X\r\n'
      'Content-Disposition: form-data; name="image_0"; filename="a.jpg"\r\n'
      'Content-Type: image/jpeg\r\n\r\n'
      'BYTES\r\n'
      '--X--\r\n',
    );
    final parts = parseMultipart(body, boundary);
    expect(parts.length, 2);
    expect(
      multipartFieldName(parts[0].headers['content-disposition']!),
      'title',
    );
    expect(utf8.decode(parts[0].body), 'Hello');
    expect(
      multipartFieldName(parts[1].headers['content-disposition']!),
      'image_0',
    );
    expect(parts[1].headers['content-type'], 'image/jpeg');
    expect(utf8.decode(parts[1].body), 'BYTES');
  });
}
