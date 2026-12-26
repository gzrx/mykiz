import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/kiz_theme.dart';
import '../util/format_utils.dart';
import '../widgets/kiz_avatar.dart';
import '../../features/auth/application/auth_provider.dart';
import '../../features/auth/presentation/change_password_dialog.dart';

/// Persistent full-width top bar: MyKIZ wordmark + admin profile menu.
class AdminTopBar extends ConsumerWidget {
  const AdminTopBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final initials = initialsFrom(user?.name);

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: KizSpacing.base),
      decoration: const BoxDecoration(
        color: KizColors.navigationBar,
        border: Border(bottom: BorderSide(color: KizColors.border)),
      ),
      child: Row(
        children: [
          Semantics(
            label: 'MyKIZ logo',
            image: true,
            child: ExcludeSemantics(
              child: Image.asset(
                'assets/branding/mykiz_logo.png',
                height: 36,
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(width: KizSpacing.sm),
          Expanded(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'MyKIZ',
                  style: KizFonts.display(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: KizColors.primary,
                  ),
                ),
                Flexible(
                  child: Text(
                    ' Admin',
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                    style: KizFonts.display(
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                      color: KizColors.background.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: KizSpacing.sm),
          PopupMenuButton<String>(
            tooltip: 'Profile menu',
            padding: EdgeInsets.zero,
            offset: const Offset(0, 48),
            onSelected: (value) {
              if (value == 'logout') {
                ref.read(authProvider.notifier).logout();
              } else if (value == 'change-password') {
                showChangePasswordDialog(context);
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      user?.name ?? '',
                      style: KizFonts.display(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(user?.role ?? ''),
                    Text(
                      user?.identifier ?? '',
                      style: KizFonts.mono(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(
                value: 'change-password',
                child: Row(
                  children: [
                    Icon(Icons.lock_outline, size: 18),
                    SizedBox(width: KizSpacing.sm),
                    Text('Change password'),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: KizColors.error, size: 18),
                    SizedBox(width: KizSpacing.sm),
                    Text('Log out', style: TextStyle(color: KizColors.error)),
                  ],
                ),
              ),
            ],
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: KizColors.background,
                shape: BoxShape.circle,
              ),
              child: KizAvatar(initials: initials, size: 36, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
