import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/theme/kiz_theme.dart';
import '../data/accommodation_repository.dart';

/// Dialog with text input for rejection reason (1-500 chars, non-whitespace).
class RejectDialog extends ConsumerStatefulWidget {
  const RejectDialog({required this.applicationId, super.key});

  final String applicationId;

  @override
  ConsumerState<RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends ConsumerState<RejectDialog> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _validateReason(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'A reason is required.';
    if (trimmed.length > 500) return 'Reason must be 500 characters or less.';
    return null;
  }

  bool get _canSubmit {
    final trimmed = _controller.text.trim();
    return trimmed.isNotEmpty && trimmed.length <= 500 && !_isSubmitting;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final repo = ref.read(accommodationRepositoryProvider);
      await repo.rejectApplication(
        widget.applicationId,
        reason: _controller.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'Failed to reject application.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reject Application'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Provide a reason for rejecting this application:'),
              const SizedBox(height: KizSpacing.sm),
              Text(
                'Rejecting will auto-refund the paid deposit.',
                style: TextStyle(
                  fontSize: 13,
                  color: KizColors.onSurface.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: KizSpacing.base),
              TextFormField(
                controller: _controller,
                maxLines: 4,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText: 'Enter rejection reason...',
                  border: OutlineInputBorder(),
                ),
                validator: _validateReason,
                onChanged: (_) => setState(() {}),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: KizSpacing.sm),
                Text(
                  _errorMessage!,
                  style: const TextStyle(color: KizColors.error, fontSize: 13),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: KizColors.error,
            foregroundColor: Colors.white,
          ),
          onPressed: _canSubmit ? _submit : null,
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Confirm Rejection'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Approval Dialog — cascading Block → Room dropdowns; bed auto-assigned
// ---------------------------------------------------------------------------

class ApprovalDialog extends ConsumerStatefulWidget {
  const ApprovalDialog({required this.application, super.key});

  final AccommodationApplication application;

  @override
  ConsumerState<ApprovalDialog> createState() => _ApprovalDialogState();
}

class _ApprovalDialogState extends ConsumerState<ApprovalDialog> {
  List<Block> _blocks = [];
  List<Room> _rooms = [];

  Block? _selectedBlock;
  Room? _selectedRoom;

  bool _isLoadingBlocks = true;
  bool _isLoadingRooms = false;
  bool _isApproving = false;
  String? _error;

  AccommodationRepository get _repo =>
      ref.read(accommodationRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _loadBlocks();
  }

  Future<void> _loadBlocks() async {
    setState(() {
      _isLoadingBlocks = true;
      _error = null;
    });
    try {
      _blocks = await _repo.listBlocks();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Failed to load blocks.';
    }
    if (mounted) setState(() => _isLoadingBlocks = false);
  }

  Future<void> _loadRooms(Block block) async {
    setState(() {
      _selectedBlock = block;
      _selectedRoom = null;
      _rooms = [];
      _isLoadingRooms = true;
      _error = null;
    });
    try {
      _rooms = await _repo.listRooms(
        blockId: block.id,
        roomType: widget.application.roomType,
      );
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Failed to load rooms.';
    }
    if (mounted) setState(() => _isLoadingRooms = false);
  }

  Future<void> _confirmApproval() async {
    if (_selectedRoom == null) return;
    setState(() {
      _isApproving = true;
      _error = null;
    });
    try {
      await _repo.approveApplication(
        widget.application.id,
        roomId: _selectedRoom!.id,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ConflictException catch (e) {
      // ponytail: ROOM_FULL — refresh dropdowns so admin can re-select
      setState(() {
        _error = e.message;
        _isApproving = false;
      });
      _refreshDropdowns();
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _isApproving = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Approval failed. Please try again.';
        _isApproving = false;
      });
    }
  }

  /// Re-fetches rooms after a ROOM_FULL error.
  Future<void> _refreshDropdowns() async {
    if (_selectedBlock != null) {
      await _loadRooms(_selectedBlock!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Approve Application'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Assign a room to ${widget.application.studentName ?? 'this student'}.',
              style: theme.textTheme.bodyMedium,
            ),
            Padding(
              padding: const EdgeInsets.only(top: KizSpacing.xs),
              child: Text(
                'Room type: ${_formatRoomType(widget.application.roomType)}',
                style: theme.textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: KizSpacing.base),
            if (_isLoadingBlocks)
              const Center(child: CircularProgressIndicator())
            else ...[
              // Block dropdown
              DropdownButtonFormField<Block>(
                key: ValueKey('block_${_blocks.length}'),
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Block',
                  isDense: true,
                ),
                initialValue: _selectedBlock,
                items: [
                  for (final block in _blocks)
                    DropdownMenuItem(value: block, child: Text(block.name)),
                ],
                onChanged: (block) {
                  if (block != null) _loadRooms(block);
                },
              ),
              const SizedBox(height: KizSpacing.sm),
              // Room dropdown
              if (_isLoadingRooms)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: KizSpacing.sm),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_selectedBlock != null)
                DropdownButtonFormField<Room>(
                  key: ValueKey('room_${_selectedBlock?.id}_${_rooms.length}'),
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Room',
                    isDense: true,
                  ),
                  initialValue: _selectedRoom,
                  items: [
                    for (final room in _rooms)
                      DropdownMenuItem(
                        value: room,
                        child: Text(
                          '${room.roomNumber} (${_formatRoomType(room.roomType)})',
                        ),
                      ),
                  ],
                  onChanged: (room) {
                    if (room != null) setState(() => _selectedRoom = room);
                  },
                ),
            ],
            if (_error != null) ...[
              const SizedBox(height: KizSpacing.sm),
              Text(
                _error!,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: KizColors.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isApproving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed:
              _selectedRoom != null && !_isApproving ? _confirmApproval : null,
          child: _isApproving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Confirm Approval'),
        ),
      ],
    );
  }

  String _formatRoomType(String type) => switch (type) {
        'single' => 'Single',
        'twin_sharing' => 'Twin Sharing',
        _ => type,
      };
}

/// Shows the approval dialog; resolves true when an approval succeeded.
Future<bool?> showApproveDialog(
  BuildContext context,
  AccommodationApplication application,
) =>
    showDialog<bool>(
      context: context,
      builder: (_) => ApprovalDialog(application: application),
    );

/// Shows the rejection dialog; resolves true when a rejection succeeded.
Future<bool?> showRejectDialog(BuildContext context, String applicationId) =>
    showDialog<bool>(
      context: context,
      builder: (_) => RejectDialog(applicationId: applicationId),
    );
