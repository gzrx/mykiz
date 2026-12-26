import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/util/nav.dart';
import '../../../core/widgets/widgets.dart';
import '../application/students_provider.dart';

/// Read-only admin view of a single student: identity + personal + studies +
/// derived accommodation status. NRIC/passport is masked.
class StudentDetailScreen extends ConsumerWidget {
  const StudentDetailScreen({super.key, required this.studentId});

  final String studentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(studentDetailProvider(studentId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.backOr(AppRoutes.students),
        ),
      ),
      body: profileAsync.when(
        data: (p) => _Body(profile: p),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: KizColors.error),
              const SizedBox(height: KizSpacing.base),
              const Text('Could not load this student.'),
              const SizedBox(height: KizSpacing.base),
              ElevatedButton(
                onPressed: () =>
                    ref.invalidate(studentDetailProvider(studentId)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.profile});
  final StudentProfile profile;

  @override
  Widget build(BuildContext context) {
    final a = profile.accommodation;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(KizSpacing.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  KizPhotoAvatar(
                    name: profile.name,
                    photoKey: profile.photoKey,
                    radius: 36,
                  ),
                  const SizedBox(width: KizSpacing.base),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(profile.name,
                            style: KizFonts.display(
                                fontSize: 24, fontWeight: FontWeight.w700)),
                        const SizedBox(height: KizSpacing.xs),
                        Text(profile.matric, style: KizFonts.mono(fontSize: 14)),
                      ],
                    ),
                  ),
                  _ResidentBadge(isResident: a.isResident),
                ],
              ),
              const SizedBox(height: KizSpacing.lg),

              _Section(title: 'Personal', rows: [
                ('Email', profile.email),
                ('Phone', profile.phone),
                ('Nationality', profile.nationality),
                ('NRIC / Passport', _maskDoc(profile.idDocument)),
              ]),
              const SizedBox(height: KizSpacing.base),

              _Section(title: 'Studies', rows: [
                ('Programme', profile.programme),
                ('Faculty', profile.faculty),
                ('Level', _titleCase(profile.studyLevel)),
                ('Year', profile.studyYear?.toString()),
                ('Semester', profile.studySemester?.toString()),
              ]),
              const SizedBox(height: KizSpacing.base),

              _Section(
                title: 'Accommodation',
                rows: a.applicationStatus == null
                    ? const [('', 'No accommodation application')]
                    : [
                        ('Application status',
                            _titleCase(a.applicationStatus?.replaceAll('_', ' '))),
                        ('Block', a.block),
                        ('Room', a.room),
                        ('Bed', a.bed),
                      ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String? _maskDoc(String? doc) {
    if (doc == null || doc.isEmpty) return null;
    if (doc.length <= 4) return '••••';
    return '••••••${doc.substring(doc.length - 4)}';
  }
}

String? _titleCase(String? s) {
  if (s == null || s.isEmpty) return s;
  return s
      .split(' ')
      .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
      .join(' ');
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows});
  final String title;
  final List<(String, String?)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: KizColors.surface,
        borderRadius: BorderRadius.circular(KizRadius.card),
        border: Border.all(color: KizColors.cardBorder),
      ),
      padding: const EdgeInsets.all(KizSpacing.base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              style: KizFonts.display(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: KizSpacing.sm),
          for (final row in rows) ...[
            const Divider(height: KizSpacing.md),
            _InfoRow(label: row.$1, value: row.$2),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final display = (value == null || value!.isEmpty) ? '—' : value!;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty)
          Flexible(
            child: Text(label,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: KizColors.onSurface)),
          ),
        const SizedBox(width: KizSpacing.base),
        Flexible(
          child: Text(display,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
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
          horizontal: KizSpacing.md, vertical: KizSpacing.xs),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(KizRadius.button),
        border: Border.all(color: color),
      ),
      child: Text(isResident ? 'Resident' : 'Non-resident',
          style: Theme.of(context).textTheme.labelMedium),
    );
  }
}
