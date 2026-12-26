import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../application/accommodation_provider.dart';

/// Full-screen QR scanner. Scans one token, redeems it, and pops with `true`
/// on success. [title] labels the action ("Check In" / "Check Out").
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key, required this.title, this.onRedeem});
  final String title;

  /// Redeems the scanned raw token. Returns null on success, or an error
  /// message string on failure. When null, falls back to accommodation redeem.
  final Future<String?> Function(String rawToken)? onRedeem;

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  final _controller = MobileScannerController();
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handled) return;
    final raw = capture.barcodes
        .map((b) => b.rawValue)
        .firstWhere((v) => v != null && v.isNotEmpty, orElse: () => null);
    if (raw == null) return;
    _handled = true;
    await _controller.stop();

    if (widget.onRedeem != null) {
      final error = await widget.onRedeem!(raw);
      if (!mounted) return;
      if (error == null) {
        Navigator.of(context).pop(true);
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error)));
        _handled = false;
        await _controller.start();
      }
      return;
    }

    final notifier = ref.read(checkinRedeemProvider.notifier);
    await notifier.redeem(raw);
    final state = ref.read(checkinRedeemProvider);
    if (!mounted) return;

    if (state.isSuccess) {
      notifier.reset();
      ref.invalidate(myAccommodationAppsProvider);
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.errorMessage ?? 'Scan failed')),
      );
      notifier.reset();
      _handled = false;
      await _controller.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Stack(
        alignment: Alignment.center,
        children: [
          MobileScanner(controller: _controller, onDetect: _onDetect),
          const _ScannerReticle(),
          const Positioned(
            bottom: 48,
            left: 24,
            right: 24,
            child: Text(
              'Point at the QR code shown by the KIZ office',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerReticle extends StatelessWidget {
  const _ScannerReticle();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      height: 240,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.white, width: 3),
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }
}
