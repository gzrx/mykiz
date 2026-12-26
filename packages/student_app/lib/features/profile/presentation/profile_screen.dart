import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/kiz_avatar.dart';
import '../../auth/application/auth_provider.dart';
import '../application/profile_provider.dart';

/// Student profile page: identity + personal + studies + derived accommodation.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(myProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          if (profileAsync.hasValue)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit profile',
              onPressed: () => context.push('${AppRoutes.profile}/edit'),
            ),
        ],
      ),
      body: SafeArea(
        child: profileAsync.when(
          data: (p) => _ProfileBody(profile: p),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => _ErrorState(
            onRetry: () => ref.invalidate(myProfileProvider),
          ),
        ),
      ),
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({required this.profile});
  final StudentProfile profile;

  @override
  Widget build(BuildContext context) {
    final a = profile.accommodation;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(KizSpacing.base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: KizSpacing.md),
          Center(
            child: Column(
              children: [
                _ProfilePhoto(profile: profile),
                const SizedBox(height: KizSpacing.md),
                Text(profile.name,
                    style: KizFonts.display(
                        fontSize: 24, fontWeight: FontWeight.w600)),
                const SizedBox(height: KizSpacing.xs),
                Text(profile.matric, style: KizFonts.mono(fontSize: 14)),
              ],
            ),
          ),
          const SizedBox(height: KizSpacing.xl),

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
            trailing: _ResidentBadge(isResident: a.isResident),
            rows: a.isResident
                ? [
                    ('Block', a.block),
                    ('Room', a.room),
                    ('Bed', a.bed),
                    ('Status', _titleCase(a.applicationStatus?.replaceAll('_', ' '))),
                  ]
                : const [('', 'Not a KIZ resident')],
          ),
          const SizedBox(height: KizSpacing.xl),
          OutlinedButton.icon(
            onPressed: () =>
                context.push('${AppRoutes.profile}/change-password'),
            icon: const Icon(Icons.lock_outline),
            label: const Text('Change password'),
          ),
          const SizedBox(height: KizSpacing.base),
          _LogoutButton(),
          const SizedBox(height: KizSpacing.base),
        ],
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

class _ProfilePhoto extends ConsumerWidget {
  const _ProfilePhoto({required this.profile});
  final StudentProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = profile.photoKey;
    if (key == null || key.isEmpty) {
      return KizAvatar(
          initials: _initials(profile.name), size: 88, fontSize: 32);
    }
    final bytesAsync = ref.watch(profileImageProvider(key));
    return bytesAsync.when(
      data: (bytes) => CircleAvatar(radius: 44, backgroundImage: MemoryImage(bytes)),
      loading: () => const SizedBox(
          width: 88, height: 88, child: Center(child: CircularProgressIndicator())),
      error: (_, __) =>
          KizAvatar(initials: _initials(profile.name), size: 88, fontSize: 32),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows, this.trailing});
  final String title;
  final List<(String, String?)> rows;
  final Widget? trailing;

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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(title,
                    overflow: TextOverflow.ellipsis,
                    style: KizFonts.display(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              if (trailing != null) trailing!,
            ],
          ),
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

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 40, color: KizColors.error),
          const SizedBox(height: KizSpacing.md),
          const Text('Could not load your profile.'),
          const SizedBox(height: KizSpacing.md),
          OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _LogoutButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ElevatedButton.icon(
      onPressed: () async {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Log out?'),
            content: const Text('You will need to sign in again.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel')),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Log out')),
            ],
          ),
        );
        if (confirmed == true) {
          ref.read(authProvider.notifier).logout();
        }
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: KizColors.error,
        foregroundColor: Colors.white,
      ),
      icon: const Icon(Icons.logout),
      label: const Text('Log out'),
    );
  }
}
