import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/kiz_theme.dart';
import '../data/module_registry.dart';

/// A single tappable tile in the dashboard grid.
/// Renders icon + label with optional async badge.
class ModuleTile extends ConsumerStatefulWidget {
  const ModuleTile({super.key, required this.entry});

  final ModuleRegistryEntry entry;

  @override
  ConsumerState<ModuleTile> createState() => _ModuleTileState();
}

class _ModuleTileState extends ConsumerState<ModuleTile> {
  String? _badgeText;

  @override
  void initState() {
    super.initState();
    _loadBadge();
  }

  Future<void> _loadBadge() async {
    final provider = widget.entry.badgeProvider;
    if (provider == null) return;
    try {
      final text = await provider(ref);
      if (mounted) setState(() => _badgeText = text);
    } catch (_) {
      // ponytail: badge provider failure → no badge, per spec.
    }
  }

  void _onTap() {
    try {
      context.push(widget.entry.routePath);
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Module unavailable')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: KizColors.surface,
        borderRadius: BorderRadius.circular(KizRadius.card),
        border: Border.all(color: KizColors.cardBorder),
        boxShadow: const [
          BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _onTap,
          borderRadius: BorderRadius.circular(KizRadius.card),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: const EdgeInsets.all(KizSpacing.base),
                child: Row(
                  children: [
                    _iconChip(),
                    const SizedBox(width: KizSpacing.base),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.entry.label,
                            style: KizFonts.display(
                                fontSize: 18, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.entry.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    if (_badgeText != null) ...[
                      const SizedBox(width: KizSpacing.sm),
                      _countBadge(_badgeText!),
                    ],
                  ],
                ),
              ),
              // Decorative "pinned notice" dot.
              Positioned(
                top: KizSpacing.sm,
                left: KizSpacing.sm,
                child: ExcludeSemantics(
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: KizColors.cork,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconChip() {
    final color = widget.entry.iconColor;
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: Icon(widget.entry.icon, size: 22, color: color),
    );
  }

  Widget _countBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: KizColors.moss,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: KizColors.onBackground,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
