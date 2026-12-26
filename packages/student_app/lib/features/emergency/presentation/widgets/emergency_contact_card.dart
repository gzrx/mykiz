import 'package:flutter/material.dart';

import '../../../../core/theme/kiz_theme.dart';
import '../../domain/emergency_contact.dart';

/// One tappable contact row: action-type icon, name, "when to contact"
/// guidance, and the value itself. The whole card launches the contact intent.
class EmergencyContactCard extends StatelessWidget {
  const EmergencyContactCard({
    super.key,
    required this.contact,
    required this.onTap,
  });

  final EmergencyContact contact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: KizColors.surface,
        borderRadius: BorderRadius.circular(KizRadius.card),
        border: Border.all(color: KizColors.cardBorder),
        boxShadow: const [
          BoxShadow(
              color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(KizSpacing.base),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _iconChip(),
                const SizedBox(width: KizSpacing.base),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        contact.name,
                        style: KizFonts.display(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        contact.whenToContact,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 13,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: KizSpacing.sm),
                      Text(
                        contact.displayValue,
                        style: KizFonts.mono(
                          fontSize: 13,
                          color: KizColors.secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: KizSpacing.sm),
                const Icon(Icons.chevron_right,
                    color: KizColors.cork, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _iconChip() {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: contact.actionColor.withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      child: Icon(contact.actionIcon, size: 22, color: contact.actionColor),
    );
  }
}
