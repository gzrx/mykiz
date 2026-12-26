import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/kiz_theme.dart';
import '../application/overview_providers.dart';

/// Admin landing page: a duty-roster of actionable count tiles, grouped by
/// what they ask of the admin, each linking to its module.
class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(overviewCountsProvider);
    void refresh() => ref.invalidate(overviewCountsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Overview')),
      body: async.when(
        loading: () => const _OverviewBody(child: _SkeletonGrid()),
        error: (e, _) => _OverviewError(onRetry: refresh),
        data: (c) => _OverviewBody(
          child: _OverviewContent(counts: c, onRefresh: refresh),
        ),
      ),
    );
  }
}

/// Shared scroll + max-width frame so every state (loading/error/data) sits in
/// the same measured column.
class _OverviewBody extends StatelessWidget {
  const _OverviewBody({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(KizSpacing.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: child,
        ),
      ),
    );
  }
}

class _OverviewContent extends StatelessWidget {
  const _OverviewContent({required this.counts, required this.onRefresh});
  final OverviewCounts counts;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final action = <_TileSpec>[
      _TileSpec(
        label: 'Submitted complaints',
        caption: 'Awaiting triage',
        metric: counts.submittedComplaints,
        icon: Icons.report_problem_outlined,
        tone: _Tone.danger,
        route: AppRoutes.complaints,
      ),
      _TileSpec(
        label: 'Pending bookings',
        caption: 'Awaiting approval',
        metric: counts.pendingBookings,
        icon: Icons.event_available_outlined,
        tone: _Tone.info,
        route: AppRoutes.bookings,
      ),
      _TileSpec(
        label: 'New applications',
        caption: 'New, unreviewed',
        metric: counts.submittedApplications,
        icon: Icons.assignment_outlined,
        tone: _Tone.info,
        route: AppRoutes.accommodation,
      ),
      _TileSpec(
        label: 'Pending check-ins',
        caption: 'Approved, not yet in',
        metric: counts.pendingCheckIns,
        icon: Icons.login_outlined,
        tone: _Tone.info,
        route: AppRoutes.accommodation,
      ),
    ];
    final capacity = <_TileSpec>[
      _TileSpec(
        label: 'Near-full blocks',
        caption: 'At or above 80% occupied',
        metric: counts.nearFullBlocks,
        icon: Icons.apartment_outlined,
        tone: _Tone.warn,
        route: AppRoutes.accommodation,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Masthead(counts: counts, onRefresh: onRefresh),
        const SizedBox(height: KizSpacing.xl),
        if (counts.allClear) ...[
          const _AllClearBanner(),
          const SizedBox(height: KizSpacing.xl),
        ],
        const _SectionEyebrow('Needs action'),
        const SizedBox(height: KizSpacing.md),
        _TileGrid(tiles: action),
        const SizedBox(height: KizSpacing.xl),
        const _SectionEyebrow('Capacity'),
        const SizedBox(height: KizSpacing.md),
        _TileGrid(tiles: capacity),
      ],
    );
  }
}

// ── Masthead ────────────────────────────────────────────────────────────────

class _Masthead extends StatelessWidget {
  const _Masthead({required this.counts, required this.onRefresh});
  final OverviewCounts counts;
  final VoidCallback onRefresh;

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String get _stamp {
    final t = counts.fetchedAt;
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return 'Updated $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtitle = counts.allClear
        ? "You're all caught up."
        : 'Here is what needs you today.';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_greeting, style: theme.textTheme.displaySmall),
              const SizedBox(height: KizSpacing.xs),
              Row(
                children: [
                  Flexible(
                    child: Text(subtitle, style: theme.textTheme.bodyMedium),
                  ),
                  const SizedBox(width: KizSpacing.sm),
                  Text('·',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: KizColors.border)),
                  const SizedBox(width: KizSpacing.sm),
                  Text(_stamp, style: KizFonts.mono(fontSize: 12)),
                ],
              ),
              if (counts.anyFailed) ...[
                const SizedBox(height: KizSpacing.sm),
                Row(
                  children: [
                    const Icon(Icons.cloud_off_outlined,
                        size: 16, color: KizColors.error),
                    const SizedBox(width: KizSpacing.xs),
                    Flexible(
                      child: Text(
                        "Some figures couldn't load — refresh to retry.",
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: KizColors.error),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: KizSpacing.base),
        OutlinedButton.icon(
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Refresh'),
        ),
      ],
    );
  }
}

// ── Section eyebrow (typeset roster header) ──────────────────────────────────

class _SectionEyebrow extends StatelessWidget {
  const _SectionEyebrow(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label.toUpperCase(),
          style: KizFonts.mono(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: KizColors.secondary,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(width: KizSpacing.base),
        const Expanded(child: Divider(color: KizColors.border, thickness: 1)),
      ],
    );
  }
}

// ── Responsive tile grid ─────────────────────────────────────────────────────

class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.tiles});
  final List<_TileSpec> tiles;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = KizSpacing.base;
        final cols = (constraints.maxWidth / 260).floor().clamp(1, 4);
        final tileW =
            (constraints.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final t in tiles)
              SizedBox(
                width: tileW,
                child: _StatTile(spec: t),
              ),
          ],
        );
      },
    );
  }
}

// ── Stat tile ────────────────────────────────────────────────────────────────

enum _Tone { danger, info, warn }

class _TileSpec {
  const _TileSpec({
    required this.label,
    required this.caption,
    required this.metric,
    required this.icon,
    required this.tone,
    required this.route,
  });

  final String label;
  final String caption;
  final Metric metric;
  final IconData icon;
  final _Tone tone;
  final String route;
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.spec});
  final _TileSpec spec;

  Color get _toneColor => switch (spec.tone) {
        _Tone.danger => KizColors.error,
        _Tone.warn => KizColors.cork,
        _Tone.info => KizColors.secondary,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final failed = spec.metric.failed;
    final value = spec.metric.value;
    // A tile only "lights up" when it has something to act on. A genuine zero
    // stays calm/neutral so attention lands where it's needed.
    final active = !failed && value > 0;
    final accent = failed
        ? KizColors.error
        : (active ? _toneColor : KizColors.border);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go(spec.route),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: accent),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(KizSpacing.base),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _IconChip(icon: spec.icon, color: accent),
                          const Spacer(),
                          Icon(Icons.chevron_right,
                              size: 18,
                              color: KizColors.onSurface
                                  .withValues(alpha: 0.4)),
                        ],
                      ),
                      const SizedBox(height: KizSpacing.base),
                      if (failed)
                        Text('—',
                            style: theme.textTheme.displaySmall
                                ?.copyWith(color: KizColors.border))
                      else
                        Text('$value',
                            style: theme.textTheme.displaySmall),
                      const SizedBox(height: KizSpacing.xs),
                      Text(
                        spec.label,
                        style: theme.textTheme.labelLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        failed ? "Couldn't load" : spec.caption,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: failed
                              ? KizColors.error
                              : KizColors.onSurface.withValues(alpha: 0.7),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconChip extends StatelessWidget {
  const _IconChip({required this.icon, required this.color});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(KizSpacing.sm),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(KizRadius.button),
      ),
      child: Icon(icon, size: 20, color: color),
    );
  }
}

// ── All-caught-up banner ─────────────────────────────────────────────────────

class _AllClearBanner extends StatelessWidget {
  const _AllClearBanner();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(KizSpacing.base),
      decoration: BoxDecoration(
        color: KizColors.moss.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(KizRadius.card),
        border: Border.all(color: KizColors.moss.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, color: KizColors.secondary),
          const SizedBox(width: KizSpacing.md),
          Expanded(
            child: Text(
              'All caught up. Nothing needs your attention right now.',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: KizColors.onBackground),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Loading skeleton ─────────────────────────────────────────────────────────

class _SkeletonGrid extends StatelessWidget {
  const _SkeletonGrid();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SkeletonBar(width: 220, height: 28),
        const SizedBox(height: KizSpacing.sm),
        const _SkeletonBar(width: 300, height: 14),
        const SizedBox(height: KizSpacing.xl),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = KizSpacing.base;
            final cols = (constraints.maxWidth / 260).floor().clamp(1, 4);
            final tileW = (constraints.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var i = 0; i < 4; i++)
                  SizedBox(
                    width: tileW,
                    height: 148,
                    child: const Card(
                      child: Padding(
                        padding: EdgeInsets.all(KizSpacing.base),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SkeletonBar(width: 36, height: 36),
                            Spacer(),
                            _SkeletonBar(width: 48, height: 28),
                            SizedBox(height: KizSpacing.sm),
                            _SkeletonBar(width: 120, height: 12),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({required this.width, required this.height});
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: KizColors.border.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(KizRadius.button),
      ),
    );
  }
}

// ── Whole-page error ─────────────────────────────────────────────────────────

class _OverviewError extends StatelessWidget {
  const _OverviewError({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: KizColors.error, size: 40),
          const SizedBox(height: KizSpacing.sm),
          const Text('Could not load the overview.'),
          const SizedBox(height: KizSpacing.base),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
