import 'dart:async';
import 'dart:io';

import 'package:backend/services/booking_service.dart';
import 'package:backend/services/database.dart';
import 'package:dart_frog/dart_frog.dart';

/// Custom Dart Frog entrypoint: run migrations + seed-if-empty before serving,
/// then start a periodic no-show sweep.
Future<HttpServer> run(Handler handler, InternetAddress ip, int port) async {
  try {
    await Database.migrate();
    await Database.seedIfEmpty();
  } catch (e) {
    stderr.writeln('Startup migrate/seed failed (continuing): $e');
  }

  // Periodic no-show sweep (single-instance deploy; no distributed lock needed).
  var sweeping = false;
  Timer.periodic(const Duration(minutes: 10), (_) async {
    if (sweeping) return; // avoid overlap on a slow DB
    sweeping = true;
    try {
      final n = await const BookingService().processNoShows();
      if (n > 0) stdout.writeln('No-show sweep: marked $n booking(s).');
    } catch (e) {
      stderr.writeln('No-show sweep failed: $e');
    } finally {
      sweeping = false;
    }
  });

  return serve(handler, ip, port);
}
