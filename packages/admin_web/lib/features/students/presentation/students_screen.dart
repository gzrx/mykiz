import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/refresh/refresh_on_focus.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/students_provider.dart';

/// Admin student-management list: search, residency + level filters, paginated
/// grid of student cards linking to the detail page.
class StudentsScreen extends ConsumerStatefulWidget {
  const StudentsScreen({super.key});

  @override
  ConsumerState<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends ConsumerState<StudentsScreen>
    with RefreshOnFocus<StudentsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(studentsListProvider.notifier).fetch();
    });
  }

  @override
  Future<void> onFocusRefresh() => ref.read(studentsListProvider.notifier).fetch();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(studentsListProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Students')),
      body: Column(
        children: [
          _Toolbar(state: state),
          Expanded(child: _buildBody(state)),
          if (state.meta != null) _buildPaginationBar(state),
        ],
      ),
    );
  }

  Widget _buildBody(StudentsListState state) {
    if (state.isLoading && state.students.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.errorMessage != null && state.students.isEmpty) {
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
              onPressed: () => ref.read(studentsListProvider.notifier).fetch(),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    if (state.students.isEmpty) {
      return const KizEmptyState(
        icon: Icons.group_outlined,
        title: 'No students match your filters.',
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(KizSpacing.base),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 360,
        mainAxisExtent: 132,
        crossAxisSpacing: KizSpacing.base,
        mainAxisSpacing: KizSpacing.base,
      ),
      itemCount: state.students.length,
      itemBuilder: (context, index) {
        final s = state.students[index];
        return _StudentCard(
          student: s,
          onTap: () => context.push(AppRoutes.studentDetailPath(s.userId)),
        );
      },
    );
  }

  Widget _buildPaginationBar(StudentsListState state) {
    final meta = state.meta!;
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: KizSpacing.base, vertical: KizSpacing.sm),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: KizColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Page ${meta.currentPage} of ${meta.totalPages} '
            '(${meta.totalItems} total)',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                tooltip: 'Previous page',
                onPressed: state.currentPage > 1
                    ? () =>
                        ref.read(studentsListProvider.notifier).previousPage()
                    : null,
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                tooltip: 'Next page',
                onPressed: state.currentPage < meta.totalPages
                    ? () => ref.read(studentsListProvider.notifier).nextPage()
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Toolbar extends ConsumerStatefulWidget {
  const _Toolbar({required this.state});
  final StudentsListState state;

  @override
  ConsumerState<_Toolbar> createState() => _ToolbarState();
}

class _ToolbarState extends ConsumerState<_Toolbar> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  static const _residencies = <(String?, String)>[
    (null, 'All'),
    ('resident', 'Residents'),
    ('not_resident', 'Non-residents'),
  ];
  static const _levels = <(String?, String)>[
    (null, 'All levels'),
    ('foundation', 'Foundation'),
    ('diploma', 'Diploma'),
    ('undergraduate', 'Undergraduate'),
    ('postgraduate', 'Postgraduate'),
  ];

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.state.query;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      ref.read(studentsListProvider.notifier).setQuery(value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final notifier = ref.read(studentsListProvider.notifier);

    return Container(
      padding: const EdgeInsets.all(KizSpacing.base),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: KizColors.border)),
      ),
      child: Wrap(
        spacing: KizSpacing.base,
        runSpacing: KizSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 280,
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Search name or matric',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: state.query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          notifier.setQuery('');
                        },
                      ),
              ),
            ),
          ),
          for (final (value, label) in _residencies)
            ChoiceChip(
              label: Text(label),
              selected: state.residency == value,
              onSelected: (_) => notifier.setResidency(value),
            ),
          DropdownButton<String?>(
            value: state.studyLevel,
            underline: const SizedBox.shrink(),
            hint: const Text('All levels'),
            items: [
              for (final (value, label) in _levels)
                DropdownMenuItem(value: value, child: Text(label)),
            ],
            onChanged: notifier.setStudyLevel,
          ),
        ],
      ),
    );
  }
}

class _StudentCard extends StatelessWidget {
  const _StudentCard({required this.student, required this.onTap});
  final StudentSummary student;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(KizRadius.card),
      child: Container(
        padding: const EdgeInsets.all(KizSpacing.md),
        decoration: BoxDecoration(
          color: KizColors.surface,
          borderRadius: BorderRadius.circular(KizRadius.card),
          border: Border.all(color: KizColors.cardBorder),
        ),
        child: Row(
          children: [
            KizPhotoAvatar(name: student.name, photoKey: student.photoKey),
            const SizedBox(width: KizSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(student.name,
                      style: theme.textTheme.labelLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(student.matric, style: KizFonts.mono(fontSize: 12)),
                  const SizedBox(height: KizSpacing.xs),
                  Text(
                    student.programme?.isNotEmpty == true
                        ? student.programme!
                        : 'No programme set',
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: KizColors.onSurface.withValues(alpha: 0.7)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: KizSpacing.sm),
            _ResidentBadge(isResident: student.isResident),
          ],
        ),
      ),
    );
  }
}

class _ResidentBadge extends StatelessWidget {
  const _ResidentBadge({required this.isResident});
  final bool isResident;

  @override
  Widget build(BuildContext context) {
    final color = isResident ? KizColors.cork : KizColors.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: KizSpacing.sm, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(KizRadius.button),
        border: Border.all(color: color),
      ),
      child: Text(isResident ? 'Resident' : 'Non-res',
          style: Theme.of(context).textTheme.labelSmall),
    );
  }
}
