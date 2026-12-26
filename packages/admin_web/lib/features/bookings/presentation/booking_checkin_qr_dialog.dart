import 'dart:async';

import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/kiz_theme.dart';
import '../data/bookings_repository.dart';

/// Admin check-in QR dialog. Mints a booking token, renders a QR, and polls
/// every 2s until the student redeems it (`used`). Pops `true` on success.
///
/// Shared by the bookings list (inline "Check-In" action) and the booking
/// detail screen so both entry points behave identically.
class BookingCheckinQrDialog extends ConsumerStatefulWidget {
  const BookingCheckinQrDialog({
    super.key,
    required this.bookingId,
    required this.studentName,
  });

  final String bookingId;
  final String studentName;

  @override
  ConsumerState<BookingCheckinQrDialog> createState() =>
      _BookingCheckinQrDialogState();
}

class _BookingCheckinQrDialogState
    extends ConsumerState<BookingCheckinQrDialog> {
  String? _token;
  String? _error;
  bool _windowBlocked = false;
  int _secondsLeft = 60;
  Timer? _poll;
  Timer? _countdown;

  @override
  void initState() {
    super.initState();
    _mint();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _countdown?.cancel();
    super.dispose();
  }

  Future<void> _mint() async {
    setState(() {
      _token = null;
      _error = null;
      _windowBlocked = false;
      _secondsLeft = 60;
    });
    try {
      final repo = ref.read(bookingsRepositoryProvider);
      final res =
          await repo.createBookingCheckinToken(bookingId: widget.bookingId);
      if (!mounted) return;
      setState(() => _token = res.token);
      _startTimers(res.token);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _windowBlocked =
            e.code == 'CHECKIN_NOT_OPEN' || e.code == 'CHECKIN_MISSED';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not start. Tap retry.');
    }
  }

  void _startTimers(String token) {
    _countdown = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _secondsLeft = (_secondsLeft - 1).clamp(0, 60));
      if (_secondsLeft <= 0) {
        _poll?.cancel();
        _countdown?.cancel();
        setState(() => _error = 'Code expired. Tap retry.');
      }
    });
    _poll = Timer.periodic(const Duration(seconds: 2), (_) async {
      try {
        final repo = ref.read(bookingsRepositoryProvider);
        final status = await repo.getBookingCheckinTokenStatus(token);
        if (!mounted) return;
        if (status == 'used') {
          _poll?.cancel();
          _countdown?.cancel();
          Navigator.of(context).pop(true);
        } else if (status == 'expired') {
          _poll?.cancel();
          _countdown?.cancel();
          setState(() => _error = 'Code expired. Tap retry.');
        }
      } catch (_) {
        // transient; keep polling until countdown ends
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Check-In — ${widget.studentName}'),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_error != null) ...[
              Text(_error!, style: const TextStyle(color: KizColors.error)),
              if (!_windowBlocked) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _mint,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ] else if (_token == null) ...[
              const Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ] else ...[
              QrImageView(data: _token!, version: QrVersions.auto, size: 240),
              const SizedBox(height: 12),
              Text('Ask the student to scan. Expires in $_secondsLeft s.',
                  textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
