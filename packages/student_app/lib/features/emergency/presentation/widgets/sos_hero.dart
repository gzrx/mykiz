import 'package:flutter/material.dart';

import '../../../../core/theme/kiz_theme.dart';

/// The unmissable one-tap SOS button pinned to the top of the emergency screen.
///
/// Dials campus security immediately. Rendered in the rust/error hue so it reads
/// as "the button you press when something is wrong".
class SosHero extends StatelessWidget {
  const SosHero({
    super.key,
    required this.label,
    required this.number,
    required this.onTap,
  });

  /// Action label, e.g. "Call Campus Security".
  final String label;

  /// Human-readable number shown under the label.
  final String number;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: KizColors.error,
        borderRadius: BorderRadius.circular(KizRadius.card),
        boxShadow: [
          BoxShadow(
            color: KizColors.error.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: KizSpacing.lg,
              vertical: KizSpacing.lg,
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.sos_rounded,
                      color: Colors.white, size: 30),
                ),
                const SizedBox(width: KizSpacing.base),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: KizFonts.display(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        number,
                        style: KizFonts.mono(
                          fontSize: 14,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.call, color: Colors.white, size: 26),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
