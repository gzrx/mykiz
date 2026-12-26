import 'package:flutter/material.dart';

import '../theme/kiz_theme.dart';

/// A centred empty / no-results placeholder: a muted icon, a headline, and an
/// optional supporting line. Used across list screens for a consistent look.
class KizEmptyState extends StatelessWidget {
  const KizEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
  });

  final IconData icon;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: KizColors.onSurface.withValues(alpha: 0.3)),
          const SizedBox(height: KizSpacing.base),
          Text(title, style: KizFonts.display(fontSize: 18)),
          if (message != null) ...[
            const SizedBox(height: KizSpacing.sm),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: KizColors.onSurface.withValues(alpha: 0.7),
                  ),
            ),
          ],
        ],
      ),
    );
  }
}
