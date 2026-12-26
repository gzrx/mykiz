import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/refresh/refresh_on_focus.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/complaints_provider.dart';

/// Detail screen for a single complaint (Admin Web).
///
/// Two-column on wide viewports (info left, image gallery right). Shows a
/// status control with adjacent advance/revert, an optional resolution note
/// when resolving, and the complaint's audit timeline.
class ComplaintDetailScreen extends ConsumerStatefulWidget {
  const ComplaintDetailScreen({super.key, required this.complaintId});

  final String complaintId;

  @override
  ConsumerState<ComplaintDetailScreen> createState() =>
      _ComplaintDetailScreenState();
}

class _ComplaintDetailScreenState extends ConsumerState<ComplaintDetailScreen>
    with RefreshOnFocus<ComplaintDetailScreen> {
  final _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(complaintDetailProvider.notifier)
          .fetchComplaint(widget.complaintId);
    });
  }

  @override
  Future<void> onFocusRefresh() => ref
      .read(complaintDetailProvider.notifier)
      .fetchComplaint(widget.complaintId);

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(complaintDetailProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Complaint Details')),
      body: _buildBody(state, theme),
    );
  }

  Widget _buildBody(ComplaintDetailState state, ThemeData theme) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null && state.complaint == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: KizColors.error),
            const SizedBox(height: KizSpacing.base),
            Text(state.errorMessage!,
                style: const TextStyle(color: KizColors.error)),
            const SizedBox(height: KizSpacing.base),
            ElevatedButton(
              onPressed: () => ref
                  .read(complaintDetailProvider.notifier)
                  .fetchComplaint(widget.complaintId),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final complaint = state.complaint;
    if (complaint == null) {
      return const Center(child: Text('Complaint not found.'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(KizSpacing.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth > 900;
              final info = _InfoColumn(
                complaint: complaint,
                state: state,
                theme: theme,
                noteController: _noteController,
                onChange: _changeStatus,
              );
              final gallery = _GallerySection(complaint: complaint);
              if (!wide) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    info,
                    const SizedBox(height: KizSpacing.xl),
                    gallery,
                    const SizedBox(height: KizSpacing.xl),
                    _Timeline(complaintId: complaint.id),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: info),
                      const SizedBox(width: KizSpacing.xl),
                      Expanded(flex: 2, child: gallery),
                    ],
                  ),
                  const SizedBox(height: KizSpacing.xl),
                  _Timeline(complaintId: complaint.id),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _changeStatus(String newStatus) {
    final note =
        newStatus == 'resolved' && _noteController.text.trim().isNotEmpty
            ? _noteController.text.trim()
            : null;
    ref
        .read(complaintDetailProvider.notifier)
        .changeStatus(newStatus, resolutionNote: note);
  }
}

/// Left column: status control + textual fields.
class _InfoColumn extends StatelessWidget {
  const _InfoColumn({
    required this.complaint,
    required this.state,
    required this.theme,
    required this.noteController,
    required this.onChange,
  });

  final Complaint complaint;
  final ComplaintDetailState state;
  final ThemeData theme;
  final TextEditingController noteController;
  final void Function(String newStatus) onChange;

  static const _order = ['submitted', 'in_progress', 'resolved'];

  String? get _next {
    final i = _order.indexOf(complaint.status);
    return i >= 0 && i < _order.length - 1 ? _order[i + 1] : null;
  }

  String? get _prev {
    final i = _order.indexOf(complaint.status);
    return i > 0 ? _order[i - 1] : null;
  }

  String _label(String status) => switch (status) {
        'submitted' => 'Submitted',
        'in_progress' => 'In Progress',
        'resolved' => 'Resolved',
        _ => status,
      };

  @override
  Widget build(BuildContext context) {
    final (kind, label) = KizStatusMapper.complaint(complaint.status);
    final category = ComplaintCategory.fromWire(complaint.category);
    final next = _next;
    final prev = _prev;
    final resolvingNext = next == 'resolved';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(KizSpacing.base),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    KizStatusTab(
                      kind: kind,
                      label: label,
                      color: KizStatusMapper.complaintColor(complaint.status),
                    ),
                    const Spacer(),
                    if (prev != null)
                      OutlinedButton.icon(
                        onPressed:
                            state.isAdvancing ? null : () => onChange(prev),
                        icon: const Icon(Icons.undo, size: 16),
                        label: Text('Back to ${_label(prev)}'),
                      ),
                    if (prev != null && next != null)
                      const SizedBox(width: KizSpacing.sm),
                    if (next != null)
                      ElevatedButton(
                        onPressed:
                            state.isAdvancing ? null : () => onChange(next),
                        child: state.isAdvancing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text('Mark ${_label(next)}'),
                      ),
                  ],
                ),
                if (resolvingNext) ...[
                  const SizedBox(height: KizSpacing.base),
                  TextField(
                    controller: noteController,
                    maxLines: 2,
                    maxLength: 1000,
                    decoration: const InputDecoration(
                      isDense: true,
                      labelText: 'Resolution note (optional)',
                      hintText: 'What was done to resolve this?',
                    ),
                  ),
                ],
                if (state.errorMessage != null) ...[
                  const SizedBox(height: KizSpacing.sm),
                  Text(state.errorMessage!,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: KizColors.error)),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: KizSpacing.xl),
        _field('Category', category.label, theme),
        const SizedBox(height: KizSpacing.base),
        _field('Location', complaint.location, theme),
        const SizedBox(height: KizSpacing.base),
        _field('Description', complaint.description, theme),
        const SizedBox(height: KizSpacing.base),
        _studentField(context, complaint, theme),
        const SizedBox(height: KizSpacing.base),
        _field('Submitted', formatMytDateTime(complaint.createdAt), theme),
        if (complaint.updatedAt != complaint.createdAt) ...[
          const SizedBox(height: KizSpacing.base),
          _field(
              'Last updated', formatMytDateTime(complaint.updatedAt), theme),
        ],
        if (complaint.status == 'resolved' &&
            complaint.resolutionNote != null &&
            complaint.resolutionNote!.isNotEmpty) ...[
          const SizedBox(height: KizSpacing.base),
          _field('Resolution', complaint.resolutionNote!, theme),
        ],
      ],
    );
  }

  /// "Submitted by" — shows the student's name + matric (falling back to the
  /// raw id) and links to the student's detail page.
  Widget _studentField(
      BuildContext context, Complaint complaint, ThemeData theme) {
    final hasName = complaint.studentName != null;
    final label = hasName
        ? '${complaint.studentName} (${complaint.studentMatric})'
        : complaint.studentId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Submitted by', style: theme.textTheme.labelMedium),
        const SizedBox(height: KizSpacing.xs),
        InkWell(
          onTap: () =>
              context.go(AppRoutes.studentDetailPath(complaint.studentId)),
          borderRadius: BorderRadius.circular(KizRadius.input),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: KizColors.secondary),
                ),
              ),
              const SizedBox(width: KizSpacing.xs),
              const Icon(Icons.open_in_new, size: 14, color: KizColors.secondary),
            ],
          ),
        ),
      ],
    );
  }

  Widget _field(String title, String content, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.labelMedium),
        const SizedBox(height: KizSpacing.xs),
        Text(content, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}

/// Right column: image gallery with tap-to-zoom.
class _GallerySection extends StatelessWidget {
  const _GallerySection({required this.complaint});
  final Complaint complaint;

  @override
  Widget build(BuildContext context) {
    if (complaint.imageKeys.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Images', style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: KizSpacing.sm),
          Container(
            height: 160,
            decoration: BoxDecoration(
              color: KizColors.background,
              borderRadius: BorderRadius.circular(KizRadius.card),
              border: Border.all(color: KizColors.cardBorder),
            ),
            child: Center(
              child: Text('No images attached',
                  style: Theme.of(context).textTheme.bodySmall),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Images (${complaint.imageKeys.length})',
            style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: KizSpacing.sm),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: KizSpacing.sm,
          mainAxisSpacing: KizSpacing.sm,
          children: [
            for (final key in complaint.imageKeys) _GalleryTile(imageKey: key),
          ],
        ),
      ],
    );
  }
}

class _GalleryTile extends ConsumerWidget {
  const _GalleryTile({required this.imageKey});
  final String imageKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(complaintImageProvider(imageKey));
    return async.when(
      data: (bytes) {
        if (bytes == null) {
          return const _TilePlaceholder(icon: Icons.broken_image_outlined);
        }
        return GestureDetector(
          onTap: () => showDialog<void>(
            context: context,
            builder: (_) => Dialog(
              backgroundColor: Colors.black,
              insetPadding: const EdgeInsets.all(KizSpacing.base),
              child: InteractiveViewer(
                child: Image.memory(bytes, fit: BoxFit.contain),
              ),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(KizRadius.input),
            child: Image.memory(bytes, fit: BoxFit.cover),
          ),
        );
      },
      loading: () => const _TilePlaceholder(loading: true),
      error: (_, __) =>
          const _TilePlaceholder(icon: Icons.broken_image_outlined),
    );
  }
}

class _TilePlaceholder extends StatelessWidget {
  const _TilePlaceholder({this.icon, this.loading = false});
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: KizColors.background,
        borderRadius: BorderRadius.circular(KizRadius.input),
        border: Border.all(color: KizColors.cardBorder),
      ),
      child: Center(
        child: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(icon, color: KizColors.border),
      ),
    );
  }
}

/// The complaint's audit trail.
class _Timeline extends ConsumerWidget {
  const _Timeline({required this.complaintId});
  final String complaintId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final async = ref.watch(complaintEventsProvider(complaintId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('History', style: theme.textTheme.titleMedium),
        const SizedBox(height: KizSpacing.sm),
        async.when(
          data: (events) {
            if (events.isEmpty) {
              return Text('No history yet.', style: theme.textTheme.bodySmall);
            }
            return Column(
              children: [
                for (final e in events) _TimelineRow(event: e, theme: theme),
              ],
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.all(KizSpacing.base),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, __) =>
              Text('Failed to load history.', style: theme.textTheme.bodySmall),
        ),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.event, required this.theme});
  final ComplaintEvent event;
  final ThemeData theme;

  String get _title => switch (event.eventType) {
        'created' => 'Complaint submitted',
        'updated' => 'Edited by student',
        'status_changed' =>
          'Status: ${_label(event.fromStatus)} → ${_label(event.toStatus)}',
        _ => event.eventType,
      };

  String _label(String? status) => switch (status) {
        'submitted' => 'Submitted',
        'in_progress' => 'In Progress',
        'resolved' => 'Resolved',
        _ => status ?? '—',
      };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: KizSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 3, right: KizSpacing.sm),
            child: Icon(Icons.circle, size: 8, color: KizColors.moss),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_title, style: theme.textTheme.bodyMedium),
                Text(
                  '${event.actorRole} · ${formatMytDateTime(event.createdAt)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: KizColors.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                if (event.note != null && event.note!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text('“${event.note!}”',
                        style: theme.textTheme.bodySmall),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
