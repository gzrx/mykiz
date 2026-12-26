import 'package:flutter/material.dart';

import '../../../core/theme/kiz_theme.dart';

/// The app a contact hands off to when tapped.
enum ContactAction {
  /// Opens the phone dialer (`tel:`).
  phone,

  /// Opens WhatsApp chat (`https://wa.me/<intl>`).
  whatsapp,

  /// Opens the mail composer (`mailto:`).
  email,
}

/// Grouping used to lay out the emergency screen into sections.
enum EmergencyCategory {
  emergency,
  health,
  safety,
  college;

  /// Section heading shown to the student.
  String get label => switch (this) {
        EmergencyCategory.emergency => 'Emergency',
        EmergencyCategory.health => 'Health · PKU',
        EmergencyCategory.safety => 'Safety · Security',
        EmergencyCategory.college => 'College Office',
      };

  /// Section icon.
  IconData get icon => switch (this) {
        EmergencyCategory.emergency => Icons.emergency_outlined,
        EmergencyCategory.health => Icons.local_hospital_outlined,
        EmergencyCategory.safety => Icons.shield_outlined,
        EmergencyCategory.college => Icons.apartment_outlined,
      };
}

/// A single actionable contact: who they are, when to reach them, and the app
/// that opens on tap.
///
/// [dialValue] is the international-format digits (no `+`, no spaces) used by
/// WhatsApp — e.g. `60389214444`. [displayValue] is the human-readable form used
/// for the phone dialer and shown on screen — e.g. `03-8921 4444`.
@immutable
class EmergencyContact {
  const EmergencyContact({
    required this.name,
    required this.whenToContact,
    required this.displayValue,
    required this.dialValue,
    required this.action,
    required this.category,
  });

  /// Who you are contacting, e.g. "UKM Security — 24h Emergency Line".
  final String name;

  /// Plain-language guidance on when a student should use this contact.
  final String whenToContact;

  /// Human-readable value shown on the card (phone number or email address).
  final String displayValue;

  /// International-format digits for WhatsApp; equals [displayValue] for email.
  final String dialValue;

  final ContactAction action;
  final EmergencyCategory category;

  /// The deep-link launched when the card is tapped.
  ///
  /// Uses [displayValue] for `tel:` (dialers accept the local form) and stripped
  /// digits are not needed there; WhatsApp needs the full international
  /// [dialValue]; email packs the address into a `mailto:` path.
  Uri get launchUri => switch (action) {
        ContactAction.phone =>
          Uri(scheme: 'tel', path: displayValue.replaceAll(' ', '')),
        ContactAction.whatsapp => Uri.parse('https://wa.me/$dialValue'),
        ContactAction.email => Uri(scheme: 'mailto', path: displayValue),
      };

  /// Leading glyph reflecting the launch target.
  IconData get actionIcon => switch (action) {
        ContactAction.phone => Icons.call_outlined,
        ContactAction.whatsapp => Icons.chat_outlined,
        ContactAction.email => Icons.mail_outline,
      };

  /// Accent used for the leading icon chip. WhatsApp reads as its own brand-ish
  /// green; the rest sit in the KIZ olive family.
  Color get actionColor => switch (action) {
        ContactAction.phone => KizColors.secondary,
        ContactAction.whatsapp => KizColors.moss,
        ContactAction.email => KizColors.cork,
      };
}
