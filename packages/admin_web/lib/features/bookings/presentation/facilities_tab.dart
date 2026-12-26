import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/refresh/refresh_on_focus.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/bookings_provider.dart';
import '../data/bookings_repository.dart';

/// Tab for managing facilities: toggle active, change approval mode, manage slots.
class FacilitiesTab extends ConsumerStatefulWidget {
  const FacilitiesTab({super.key});

  @override
  ConsumerState<FacilitiesTab> createState() => _FacilitiesTabState();
}

class _FacilitiesTabState extends ConsumerState<FacilitiesTab>
    with RefreshOnFocus<FacilitiesTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(facilitiesProvider.notifier).fetch();
    });
  }

  @override
  Future<void> onFocusRefresh() =>
      ref.read(facilitiesProvider.notifier).fetch();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(facilitiesProvider);
    final theme = Theme.of(context);

    if (state.isLoading && state.facilities.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null && state.facilities.isEmpty) {
      return Center(
        child: Text(
          state.errorMessage!,
          style: theme.textTheme.bodyMedium?.copyWith(color: KizColors.error),
        ),
      );
    }

    if (state.facilities.isEmpty) {
      return const Center(child: Text('No facilities configured'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(KizSpacing.base),
          child: Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () => showFacilityDialog(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('Add Facility'),
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(KizSpacing.base),
            itemCount: state.facilities.length,
            separatorBuilder: (_, __) => const SizedBox(height: KizSpacing.md),
            itemBuilder: (context, index) {
              final facility = state.facilities[index];
              return _FacilityCard(facility: facility);
            },
          ),
        ),
      ],
    );
  }
}

/// Shows the add/edit facility dialog. When [facility] is null, creates a new
/// one; otherwise edits the given facility's name/capacity/description/approval.
void showFacilityDialog(
  BuildContext context,
  WidgetRef ref, {
  Facility? facility,
}) {
  final nameCtrl = TextEditingController(text: facility?.name ?? '');
  final capacityCtrl =
      TextEditingController(text: facility?.capacity.toString() ?? '');
  final descCtrl = TextEditingController(text: facility?.description ?? '');
  var approvalMode = facility?.approvalMode ?? 'manual';
  final isEdit = facility != null;

  showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        title: Text(isEdit ? 'Edit Facility' : 'Add Facility'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: KizSpacing.base),
              TextField(
                controller: capacityCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Capacity'),
              ),
              const SizedBox(height: KizSpacing.base),
              TextField(
                controller: descCtrl,
                decoration:
                    const InputDecoration(labelText: 'Description (optional)'),
                maxLines: 2,
              ),
              const SizedBox(height: KizSpacing.base),
              Row(
                children: [
                  const Text('Approval: '),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'auto', label: Text('Auto')),
                      ButtonSegment(value: 'manual', label: Text('Manual')),
                    ],
                    selected: {approvalMode},
                    onSelectionChanged: (v) =>
                        setLocal(() => approvalMode = v.first),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              final capacity = int.tryParse(capacityCtrl.text.trim());
              if (name.isEmpty || capacity == null || capacity <= 0) return;
              final desc =
                  descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim();
              final notifier = ref.read(facilitiesProvider.notifier);
              if (isEdit) {
                await notifier.updateFacilityDetails(
                  facility.id,
                  name: name,
                  description: desc,
                  capacity: capacity,
                );
                if (approvalMode != facility.approvalMode) {
                  await notifier.updateApprovalMode(facility.id, approvalMode);
                }
              } else {
                await notifier.createFacility(
                  name: name,
                  capacity: capacity,
                  description: desc,
                  approvalMode: approvalMode,
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(isEdit ? 'Save' : 'Add'),
          ),
        ],
      ),
    ),
  );
}

class _FacilityCard extends ConsumerWidget {
  const _FacilityCard({required this.facility});

  final Facility facility;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Card(
      child: ExpansionTile(
        title: Text(
          facility.name,
          style: theme.textTheme.titleMedium,
        ),
        subtitle: Text(
          'Capacity: ${facility.capacity} • ${facility.approvalMode}',
          style: theme.textTheme.bodySmall,
        ),
        trailing: Switch(
          value: facility.isActive,
          onChanged: (v) => ref
              .read(facilitiesProvider.notifier)
              .toggleActive(facility.id, isActive: v),
        ),
        children: [
          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: KizColors.border)),
            ),
            padding: const EdgeInsets.all(KizSpacing.base),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () =>
                        showFacilityDialog(context, ref, facility: facility),
                    icon: const Icon(Icons.edit, size: 18),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(height: KizSpacing.sm),
                // Approval mode toggle
                Row(
                  children: [
                    const Text('Approval Mode: '),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'auto', label: Text('Auto')),
                        ButtonSegment(value: 'manual', label: Text('Manual')),
                      ],
                      selected: {facility.approvalMode},
                      onSelectionChanged: (v) => ref
                          .read(facilitiesProvider.notifier)
                          .updateApprovalMode(facility.id, v.first),
                    ),
                  ],
                ),
                const SizedBox(height: KizSpacing.base),
                // Slot configs
                Text('Slot Configs',
                    style: theme.textTheme.labelLarge),
                const SizedBox(height: KizSpacing.sm),
                _SlotConfigsList(facilityId: facility.id),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SlotConfigsList extends ConsumerStatefulWidget {
  const _SlotConfigsList({required this.facilityId});

  final String facilityId;

  @override
  ConsumerState<_SlotConfigsList> createState() => _SlotConfigsListState();
}

class _SlotConfigsListState extends ConsumerState<_SlotConfigsList> {
  List<FacilitySlotConfig>? _slots;
  bool _loading = true;
  bool _loadError = false;

  @override
  void initState() {
    super.initState();
    _loadSlots();
  }

  Future<void> _loadSlots() async {
    if (mounted) setState(() { _loading = true; _loadError = false; });
    try {
      final repo = ref.read(bookingsRepositoryProvider);
      final slots = await repo.getFacilitySlots(widget.facilityId);
      if (mounted) setState(() { _slots = slots; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _loadError = true; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LinearProgressIndicator();

    return Column(
      children: [
        if (_slots != null && _slots!.isNotEmpty)
          ..._slots!.map((slot) => ListTile(
                dense: true,
                title: Text('${slot.startTime} – ${slot.endTime}'),
                subtitle: Align(
                  alignment: Alignment.centerLeft,
                  child: KizStatusTab(
                    kind: slot.isActive
                        ? KizStatusKind.active
                        : KizStatusKind.done,
                    label: slot.isActive ? 'Active' : 'Inactive',
                  ),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: () async {
                    final repo = ref.read(bookingsRepositoryProvider);
                    await repo.deleteSlotConfig(widget.facilityId, slot.id);
                    _loadSlots();
                  },
                ),
              )),
        if (_loadError)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: KizSpacing.sm),
            child: Row(
              children: [
                const Expanded(child: Text('Could not load slots.')),
                TextButton(onPressed: _loadSlots, child: const Text('Retry')),
              ],
            ),
          )
        else if (_slots == null || _slots!.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: KizSpacing.sm),
            child: Text('No slots configured'),
          ),
        TextButton.icon(
          onPressed: () => _showAddSlotDialog(context),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add Slot'),
        ),
      ],
    );
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  void _showAddSlotDialog(BuildContext context) {
    TimeOfDay? start;
    TimeOfDay? end;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Add Slot'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('Start Time'),
                subtitle: Text(start == null ? 'Not set' : _fmt(start!)),
                trailing: const Icon(Icons.schedule),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: ctx,
                    initialTime: start ?? const TimeOfDay(hour: 8, minute: 0),
                  );
                  if (picked != null) setLocal(() => start = picked);
                },
              ),
              ListTile(
                title: const Text('End Time'),
                subtitle: Text(end == null ? 'Not set' : _fmt(end!)),
                trailing: const Icon(Icons.schedule),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: ctx,
                    initialTime: end ?? const TimeOfDay(hour: 9, minute: 0),
                  );
                  if (picked != null) setLocal(() => end = picked);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: (start == null || end == null)
                  ? null
                  : () async {
                      final repo = ref.read(bookingsRepositoryProvider);
                      await repo.addSlotConfig(
                        widget.facilityId,
                        startTime: _fmt(start!),
                        endTime: _fmt(end!),
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      _loadSlots();
                    },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }
}
