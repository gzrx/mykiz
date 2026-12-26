import 'package:flutter/material.dart';

import '../../../core/theme/kiz_theme.dart';

/// Prompts for a booking rejection reason. Returns the trimmed reason via
/// [Navigator.pop], or null if cancelled. Owns its [TextEditingController] and
/// disposes it, so callers don't leak one per open.
class RejectBookingDialog extends StatefulWidget {
  const RejectBookingDialog({super.key});

  /// Shows the dialog and resolves to the entered reason, or null if cancelled.
  static Future<String?> show(BuildContext context) {
    return showDialog<String>(
      context: context,
      builder: (_) => const RejectBookingDialog(),
    );
  }

  @override
  State<RejectBookingDialog> createState() => _RejectBookingDialogState();
}

class _RejectBookingDialogState extends State<RejectBookingDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _controller.text.trim();
    if (reason.isEmpty) return;
    Navigator.pop(context, reason);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reject Booking'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'Reason',
          hintText: 'Enter rejection reason...',
        ),
        maxLines: 3,
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: KizColors.error,
            foregroundColor: Colors.white,
          ),
          onPressed: _submit,
          child: const Text('Reject'),
        ),
      ],
    );
  }
}
