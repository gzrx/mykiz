import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/kiz_theme.dart';
import '../data/emergency_contacts.dart';
import '../domain/emergency_contact.dart';
import 'widgets/emergency_contact_card.dart';
import 'widgets/sos_hero.dart';

/// Offline directory of UKM / KIZ emergency, health, safety, and college
/// contacts. A red SOS hero dials campus security; every card below launches
/// the phone, WhatsApp, or mail app on tap.
class EmergencyScreen extends StatelessWidget {
  const EmergencyScreen({super.key});

  /// The number the top SOS hero dials — UKM Security 24h line.
  static const _sosNumber = '03-8921 4444';

  Future<void> _launch(BuildContext context, Uri uri, String appLabel) async {
    bool ok;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open $appLabel.')),
      );
    }
  }

  String _appLabel(ContactAction action) => switch (action) {
        ContactAction.phone => 'the phone app',
        ContactAction.whatsapp => 'WhatsApp',
        ContactAction.email => 'the mail app',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Emergency')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          KizSpacing.base,
          KizSpacing.base,
          KizSpacing.base,
          KizSpacing.xxl,
        ),
        children: [
          SosHero(
            label: 'Call Campus Security',
            number: '$_sosNumber · 24 hours',
            onTap: () => _launch(
              context,
              Uri(scheme: 'tel', path: _sosNumber.replaceAll(' ', '')),
              'the phone app',
            ),
          ),
          const SizedBox(height: KizSpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: KizSpacing.xs,
              vertical: KizSpacing.sm,
            ),
            child: Text(
              'Tap any contact below to call, message, or email directly.',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontSize: 13, color: KizColors.onSurface),
            ),
          ),
          for (final category in EmergencyCategory.values)
            ..._section(context, category),
        ],
      ),
    );
  }

  List<Widget> _section(BuildContext context, EmergencyCategory category) {
    final contacts =
        kEmergencyContacts.where((c) => c.category == category).toList();
    if (contacts.isEmpty) return const [];

    return [
      const SizedBox(height: KizSpacing.lg),
      Padding(
        padding: const EdgeInsets.only(
          left: KizSpacing.xs,
          bottom: KizSpacing.md,
        ),
        child: Row(
          children: [
            Icon(category.icon, size: 20, color: KizColors.secondary),
            const SizedBox(width: KizSpacing.sm),
            Text(
              category.label,
              style: KizFonts.display(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
      for (var i = 0; i < contacts.length; i++) ...[
        EmergencyContactCard(
          contact: contacts[i],
          onTap: () => _launch(
            context,
            contacts[i].launchUri,
            _appLabel(contacts[i].action),
          ),
        ),
        if (i < contacts.length - 1) const SizedBox(height: KizSpacing.md),
      ],
    ];
  }
}
