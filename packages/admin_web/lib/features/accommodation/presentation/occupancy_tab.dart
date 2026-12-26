import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/refresh/refresh_on_focus.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/occupancy_provider.dart';

/// Occupancy tab content — reuses the same provider and layout as OccupancyScreen
/// but without its own Scaffold/AppBar.
class OccupancyTab extends ConsumerStatefulWidget {
  const OccupancyTab({super.key});

  @override
  ConsumerState<OccupancyTab> createState() => _OccupancyTabState();
}

class _OccupancyTabState extends ConsumerState<OccupancyTab>
    with RefreshOnFocus<OccupancyTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(occupancyProvider.notifier).fetchBlocks();
    });
  }

  @override
  Future<void> onFocusRefresh() =>
      ref.read(occupancyProvider.notifier).fetchBlocks();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(occupancyProvider);
    final theme = Theme.of(context);

    if (state.isLoadingBlocks && state.blocks.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null && state.blocks.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: KizColors.error),
            const SizedBox(height: KizSpacing.base),
            Text(
              state.errorMessage!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: KizColors.error,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: KizSpacing.base),
            ElevatedButton(
              onPressed: () =>
                  ref.read(occupancyProvider.notifier).fetchBlocks(),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (state.blocks.isEmpty) {
      return Center(
        child: Text('No blocks found.', style: theme.textTheme.bodyLarge),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 240,
          child: ListView.builder(
            padding: const EdgeInsets.all(KizSpacing.sm),
            itemCount: state.blocks.length,
            itemBuilder: (context, index) {
              final block = state.blocks[index];
              final isSelected = block.id == state.selectedBlockId;
              return Card(
                color: isSelected
                    ? KizColors.primary.withValues(alpha: 0.15)
                    : null,
                child: ListTile(
                  title: Text(
                    block.name,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: isSelected ? KizColors.navigationBar : null,
                    ),
                  ),
                  selected: isSelected,
                  onTap: () =>
                      ref.read(occupancyProvider.notifier).selectBlock(block.id),
                ),
              );
            },
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(child: _RoomsPanel(state: state, theme: theme)),
      ],
    );
  }
}

class _RoomsPanel extends StatelessWidget {
  const _RoomsPanel({required this.state, required this.theme});

  final OccupancyState state;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    if (state.selectedBlockId == null) {
      return Center(
        child: Text(
          'Select a block to view occupancy.',
          style: theme.textTheme.bodyLarge,
        ),
      );
    }

    if (state.isLoadingRooms) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
      return Center(
        child: Text(
          state.errorMessage!,
          style: theme.textTheme.bodyMedium?.copyWith(color: KizColors.error),
        ),
      );
    }

    if (state.rooms.isEmpty) {
      return Center(
        child: Text(
          'No rooms exist for this block.',
          style: theme.textTheme.bodyLarge,
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(KizSpacing.base),
      itemCount: state.rooms.length,
      itemBuilder: (context, index) {
        final room = state.rooms[index];
        final hasVacancy = room.occupied < room.total;
        return Card(
          child: ExpansionTile(
            title: Row(
              children: [
                KizCodeTag(room.roomNumber),
                const SizedBox(width: KizSpacing.sm),
                Text(_formatRoomType(room.roomType)),
              ],
            ),
            subtitle: Text(
              '${room.occupied}/${room.total} filled'
              '${hasVacancy ? ' · ${room.total - room.occupied} vacant' : ''}',
              style: KizFonts.mono().copyWith(
                color: hasVacancy ? KizColors.secondary : null,
              ),
            ),
            childrenPadding: const EdgeInsets.symmetric(
              horizontal: KizSpacing.base,
              vertical: KizSpacing.sm,
            ),
            children: [
              if (room.occupants.isEmpty)
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: KizSpacing.sm),
                    child: Text('No occupants.'),
                  ),
                )
              else
                Wrap(
                  spacing: KizSpacing.sm,
                  runSpacing: KizSpacing.sm,
                  children: [
                    for (final o in room.occupants)
                      ActionChip(
                        avatar: const Icon(Icons.person, size: 16),
                        label: Text(o.name),
                        onPressed: () => context
                            .go(AppRoutes.studentDetailPath(o.studentId)),
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  String _formatRoomType(String type) => switch (type) {
        'single' => 'Single',
        'twin_sharing' => 'Twin Sharing',
        _ => type,
      };
}
