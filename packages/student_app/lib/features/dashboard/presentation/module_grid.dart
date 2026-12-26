import 'package:flutter/material.dart';

import '../../../core/theme/kiz_theme.dart';
import '../data/module_registry.dart';
import 'module_tile.dart';

/// Vertical stack of dashboard notice cards, one per valid module.
class ModuleGrid extends StatelessWidget {
  const ModuleGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final entries = moduleRegistry.where((e) => e.isValid).toList()
      ..sort((a, b) =>
          a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    return Column(
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          ModuleTile(entry: entries[i]),
          if (i < entries.length - 1) const SizedBox(height: KizSpacing.md),
        ],
      ],
    );
  }
}
