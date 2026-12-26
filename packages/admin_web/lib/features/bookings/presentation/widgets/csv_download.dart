import 'dart:typed_data';

import 'csv_download_stub.dart' if (dart.library.html) 'csv_download_web.dart'
    as impl;

/// Triggers a browser download of CSV [bytes] as [filename]. Delegates to a
/// `dart:html`-backed implementation on web and a stub elsewhere, so that
/// `flutter test` (which runs on the Dart VM, where `dart:html` is
/// unavailable) can still compile and run tests that transitively import
/// this file (e.g. via `reports_tab.dart` -> `app_router.dart`).
void downloadBookingsCsv(Uint8List bytes, String filename) =>
    impl.downloadBookingsCsv(bytes, filename);
