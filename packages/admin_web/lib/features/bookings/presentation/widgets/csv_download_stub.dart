import 'dart:typed_data';

/// Non-web fallback. admin_web only ships as a web app, but `flutter test`
/// runs on the Dart VM where `dart:html` doesn't exist, so this stub keeps
/// the widget tree (and its transitive imports) compiling under test.
void downloadBookingsCsv(Uint8List bytes, String filename) {
  throw UnsupportedError(
      'CSV download is only supported when running in a web browser.');
}
