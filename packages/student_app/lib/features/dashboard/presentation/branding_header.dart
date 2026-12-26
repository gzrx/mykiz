import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/util/format_utils.dart';
import '../../../core/widgets/kiz_avatar.dart';
import '../../auth/application/auth_provider.dart';
import '../../profile/application/profile_provider.dart';
import '../application/dashboard_utils.dart';

/// Dashboard masthead: tappable avatar, greeting + date, and the MyKIZ wordmark.
class BrandingHeader extends ConsumerWidget {
  const BrandingHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final greeting = formatGreeting(authState.user?.name);
    final dateLine = formatMastheadDate(DateTime.now());
    final initials = initialsFrom(authState.user?.name);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: KizSpacing.base,
            vertical: KizSpacing.md,
          ),
          child: Row(
            children: [
              Semantics(
                button: true,
                label: 'View profile',
                child: InkWell(
                  onTap: () => context.push(AppRoutes.profile),
                  borderRadius: BorderRadius.circular(24),
                  child: ExcludeSemantics(
                    child: _Avatar(initials: initials),
                  ),
                ),
              ),
              const SizedBox(width: KizSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greeting,
                      style: KizFonts.display(
                          fontSize: 22, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      dateLine,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 13,
                            color: KizColors.onSurface,
                          ),
                    ),
                  ],
                ),
              ),
              Semantics(
                label: 'MyKIZ logo',
                image: true,
                child: ExcludeSemantics(
                  child: Image.asset(
                    'assets/branding/mykiz_logo.png',
                    height: 28,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }
}

/// Dashboard avatar: shows the student's profile photo when available,
/// falling back to initials while loading, when absent, or on error.
class _Avatar extends ConsumerWidget {
  const _Avatar({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fallback = KizAvatar(initials: initials);
    final key = ref.watch(myProfileProvider).valueOrNull?.photoKey;
    if (key == null || key.isEmpty) return fallback;
    return ref.watch(profileImageProvider(key)).when(
          data: (bytes) => CircleAvatar(
            radius: 22,
            backgroundImage: MemoryImage(bytes),
          ),
          loading: () => fallback,
          error: (_, __) => fallback,
        );
  }
}
