import 'dart:convert';
import 'dart:html' as html;
import 'dart:typed_data';

/// Browser implementation: triggers a download of CSV [bytes] as [filename]
/// via a data-URL anchor click. Only ever loaded when `dart:html` is
/// available (see `csv_download.dart`'s conditional import).
void downloadBookingsCsv(Uint8List bytes, String filename) {
  final b64 = base64Encode(bytes);
  final anchor = html.AnchorElement(href: 'data:text/csv;base64,$b64')
    ..download = filename
    ..style.display = 'none';
  html.document.body!.append(anchor);
  anchor.click();
  anchor.remove();
}
