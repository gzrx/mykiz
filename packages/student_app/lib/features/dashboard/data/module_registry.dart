import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/dashboard_providers.dart';
import '../../bookings/application/bookings_provider.dart';
import '../../../core/theme/kiz_theme.dart';

/// A single module entry on the dashboard grid.
class ModuleRegistryEntry {
  const ModuleRegistryEntry({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.routePath,
    this.iconColor = KizColors.secondary,
    this.badgeProvider,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final String routePath;

  /// Distinct, meaningful accent for the icon chip (icon + tinted background).
  final Color iconColor;

  /// Optional async callback returning badge text, or null for no badge.
  /// If it throws, the tile renders without a badge.
  final Future<String?> Function(WidgetRef ref)? badgeProvider;

  bool get isValid => label.isNotEmpty && routePath.isNotEmpty;
}

/// Deduplicates entries by routePath, keeping first occurrence.
/// ponytail: O(n²) scan is fine for a handful of modules.
/// Upgrade path: use a Set<String> if registry grows past ~20 entries.
List<ModuleRegistryEntry> dedupRegistry(List<ModuleRegistryEntry> entries) {
  final seen = <String>{};
  return [
    for (final e in entries)
      if (seen.add(e.routePath)) e,
  ];
}

/// The master list of dashboard modules.
/// Add new modules here — no widget changes needed.
final List<ModuleRegistryEntry> moduleRegistry = dedupRegistry([
  ModuleRegistryEntry(
    label: 'Complaints',
    subtitle: 'Report & track issues',
    icon: Icons.report_problem_outlined,
    routePath: '/complaints',
    iconColor: const Color(0xFFB8862E), // amber — attention/warning
    badgeProvider: complaintsBadgeProvider,
  ),
  ModuleRegistryEntry(
    label: 'Accommodation',
    subtitle: 'Your room & applications',
    icon: Icons.hotel_outlined,
    routePath: '/accommodation',
    iconColor: const Color(0xFF3E7C8C), // teal — home/room
    badgeProvider: accommodationBadgeProvider,
  ),
  ModuleRegistryEntry(
    label: 'Bookings',
    subtitle: 'Facilities & schedules',
    icon: Icons.calendar_month_outlined,
    routePath: '/bookings',
    iconColor: const Color(0xFF4E6CB0), // indigo — calendar/schedule
    badgeProvider: bookingsBadgeProvider,
  ),
  const ModuleRegistryEntry(
    label: 'Directory',
    subtitle: 'Find places in & around UKM',
    icon: Icons.map_outlined,
    routePath: '/directory',
    iconColor: Color(0xFF3E8C6E), // green — map/navigation
  ),
  const ModuleRegistryEntry(
    label: 'Emergency',
    subtitle: 'Urgent help & key contacts',
    icon: Icons.emergency_outlined,
    routePath: '/emergency',
    iconColor: KizColors.error, // red — urgent
  ),
]);
