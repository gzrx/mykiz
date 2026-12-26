import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/refresh/refresh_on_focus.dart';
import '../../../core/theme/kiz_theme.dart';
import '../application/check_in_out_provider.dart';
import '../data/accommodation_repository.dart';

/// Tab listing students awaiting check-in / check-out. Tapping a student
/// opens a QR dialog the student scans to commit the transition.
///
/// The awaiting lists are cached [FutureProvider]s, so — unlike the sibling
/// tabs whose notifiers re-fetch in `initState` — they never re-run on their
/// own. This tab therefore invalidates them on mount and via [RefreshOnFocus]
/// (route-return / app-resume) to stay in step with approvals and check-ins
/// made elsewhere.
class CheckInOutTab extends ConsumerStatefulWidget {
  const CheckInOutTab({super.key});

  @override
  ConsumerState<CheckInOutTab> createState() => _CheckInOutTabState();
}

class _CheckInOutTabState extends ConsumerState<CheckInOutTab>
    with RefreshOnFocus<CheckInOutTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  Future<void> onFocusRefresh() async => _refresh();

  void _refresh() {
    ref.invalidate(awaitingCheckInProvider);
    ref.invalidate(awaitingCheckOutProvider);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final checkIn = ref.watch(awaitingCheckInProvider);
    final checkOut = ref.watch(awaitingCheckOutProvider);

    return RefreshIndicator(
      onRefresh: () async => _refresh(),
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Check-In / Check-Out', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 24),
          _Section(
            title: 'Awaiting Check-In',
            action: 'check_in',
            appsAsync: checkIn,
          ),
          const SizedBox(height: 32),
          _Section(
            title: 'Awaiting Check-Out',
            action: 'check_out',
            appsAsync: checkOut,
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.action,
    required this.appsAsync,
  });

  final String title;
  final String action;
  final AsyncValue<List<AccommodationApplication>> appsAsync;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        appsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: CircularProgressIndicator(),
          ),
          error: (_, __) => const Text('Could not load list.'),
          data: (apps) => apps.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('No students awaiting.',
                      style: TextStyle(color: KizColors.onSurface)),
                )
              : Column(
                  children: apps
                      .map((a) => _StudentTile(application: a, action: action))
                      .toList(),
                ),
        ),
      ],
    );
  }
}

class _StudentTile extends ConsumerWidget {
  const _StudentTile({required this.application, required this.action});
  final AccommodationApplication application;
  final String action;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final room = [
      if (application.assignedBlockName != null)
        'Block ${application.assignedBlockName}',
      if (application.assignedRoomNumber != null)
        'Room ${application.assignedRoomNumber}',
    ].join(' · ');

    return Card(
      child: ListTile(
        title: Text(application.studentName ?? application.id),
        subtitle: room.isEmpty ? null : Text(room),
        trailing: const Icon(Icons.qr_code_2),
        onTap: () async {
          final done = await showDialog<bool>(
            context: context,
            barrierDismissible: true,
            builder: (_) => _QrDialog(
              applicationId: application.id,
              action: action,
              studentName: application.studentName ?? 'Student',
            ),
          );
          if (done == true) {
            ref.invalidate(awaitingCheckInProvider);
            ref.invalidate(awaitingCheckOutProvider);
          }
        },
      ),
    );
  }
}

/// Mints a token, renders it as a QR, and polls status every 2s until the
/// student redeems it (`used`) or it expires. Pops `true` on success.
class _QrDialog extends ConsumerStatefulWidget {
  const _QrDialog({
    required this.applicationId,
    required this.action,
    required this.studentName,
  });
  final String applicationId;
  final String action;
  final String studentName;

  @override
  ConsumerState<_QrDialog> createState() => _QrDialogState();
}

class _QrDialogState extends ConsumerState<_QrDialog> {
  String? _token;
  String? _error;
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
      _secondsLeft = 60;
    });
    try {
      final repo = ref.read(accommodationRepositoryProvider);
      final res = await repo.createCheckinToken(
        applicationId: widget.applicationId,
        action: widget.action,
      );
      if (!mounted) return;
      setState(() => _token = res.token);
      _startTimers(res.token);
    } catch (e) {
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
        final repo = ref.read(accommodationRepositoryProvider);
        final status = await repo.getCheckinTokenStatus(token);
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
    final label = widget.action == 'check_in' ? 'Check-In' : 'Check-Out';
    return AlertDialog(
      title: Text('$label — ${widget.studentName}'),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_error != null) ...[
              Text(_error!, style: const TextStyle(color: KizColors.error)),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _mint,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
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
