import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/refresh/refresh_on_focus.dart';
import '../../../core/theme/kiz_theme.dart';
import '../application/structure_provider.dart';

/// Admin tab: manage blocks and rooms (create / edit / deactivate).
class StructureTab extends ConsumerStatefulWidget {
  const StructureTab({super.key});

  @override
  ConsumerState<StructureTab> createState() => _StructureTabState();
}

class _StructureTabState extends ConsumerState<StructureTab>
    with RefreshOnFocus<StructureTab> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(structureProvider.notifier).fetch());
  }

  @override
  Future<void> onFocusRefresh() => ref.read(structureProvider.notifier).fetch();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(structureProvider);
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(KizSpacing.base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Structure', style: theme.textTheme.headlineSmall),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _showBlockDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('Add block'),
              ),
            ],
          ),
          if (state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: KizSpacing.sm),
              child: Text(state.errorMessage!,
                  style: const TextStyle(color: KizColors.error)),
            ),
          const SizedBox(height: KizSpacing.base),
          Expanded(
            child: state.isLoading && state.blocks.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : state.blocks.isEmpty
                    ? const Center(child: Text('No blocks yet.'))
                    : ListView(
                        children: [
                          for (final block in state.blocks)
                            _BlockCard(block: block),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Future<void> _showBlockDialog(BuildContext context, {Block? existing}) async {
    final controller = TextEditingController(text: existing?.name ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add block' : 'Rename block'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Block name'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty) return;
    final notifier = ref.read(structureProvider.notifier);
    if (existing == null) {
      await notifier.addBlock(result);
    } else {
      await notifier.editBlock(existing.id, name: result);
    }
  }
}

class _BlockCard extends ConsumerWidget {
  const _BlockCard({required this.block});
  final Block block;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(structureProvider.notifier);
    return Card(
      margin: const EdgeInsets.only(bottom: KizSpacing.sm),
      child: ExpansionTile(
        title: Row(
          children: [
            Text(block.name,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(width: KizSpacing.sm),
            if (!block.isActive)
              const Chip(
                label: Text('Inactive'),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (v) {
            if (v == 'deactivate') {
              notifier.editBlock(block.id, isActive: false);
            } else if (v == 'activate') {
              notifier.editBlock(block.id, isActive: true);
            } else if (v == 'add_room') {
              _showRoomDialog(context, ref, block.id);
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'add_room', child: Text('Add room')),
            if (block.isActive)
              const PopupMenuItem(value: 'deactivate', child: Text('Deactivate'))
            else
              const PopupMenuItem(value: 'activate', child: Text('Activate')),
          ],
        ),
        children: [
          for (final room in block.rooms)
            ListTile(
              dense: true,
              title: Text('Room ${room.roomNumber}'),
              subtitle: Text(
                '${_typeLabel(room.roomType)} · '
                '${room.beds.length} bed(s)'
                '${room.isActive ? '' : ' · inactive'}',
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'single' || v == 'twin_sharing') {
                    notifier.editRoom(room.id, roomType: v);
                  } else if (v == 'deactivate') {
                    notifier.editRoom(room.id, isActive: false);
                  } else if (v == 'activate') {
                    notifier.editRoom(room.id, isActive: true);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                      value: 'single', child: Text('Set type: Single')),
                  const PopupMenuItem(
                      value: 'twin_sharing',
                      child: Text('Set type: Twin Sharing')),
                  if (room.isActive)
                    const PopupMenuItem(
                        value: 'deactivate', child: Text('Deactivate'))
                  else
                    const PopupMenuItem(
                        value: 'activate', child: Text('Activate')),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showRoomDialog(
      BuildContext context, WidgetRef ref, String blockId) async {
    final numberController = TextEditingController();
    var type = 'single';
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Add room'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: numberController,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Room number'),
              ),
              const SizedBox(height: KizSpacing.sm),
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Room type'),
                items: const [
                  DropdownMenuItem(value: 'single', child: Text('Single')),
                  DropdownMenuItem(
                      value: 'twin_sharing', child: Text('Twin Sharing')),
                ],
                onChanged: (v) => setState(() => type = v ?? 'single'),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    if (result != true) return;
    final number = numberController.text.trim();
    if (number.isEmpty) return;
    await ref.read(structureProvider.notifier).addRoom(
          blockId: blockId,
          roomNumber: number,
          roomType: type,
        );
  }

  String _typeLabel(String t) =>
      t == 'twin_sharing' ? 'Twin Sharing' : 'Single';
}
