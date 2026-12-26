import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/theme/kiz_theme.dart';
import '../../auth/application/auth_provider.dart';
import '../application/announcements_provider.dart';
import 'announcement_hero_card.dart';

/// Dashboard announcement strip: a swipeable row of the latest announcements
/// with a persistent header. The header (label + "See all") is always shown so
/// the archive stays reachable even when the strip is empty or errors. Cards
/// render only when announcements are loaded.
class AnnouncementQuickView extends ConsumerStatefulWidget {
  const AnnouncementQuickView({super.key});

  @override
  ConsumerState<AnnouncementQuickView> createState() =>
      _AnnouncementQuickViewState();
}

class _AnnouncementQuickViewState extends ConsumerState<AnnouncementQuickView> {
  static const int _maxCards = 5;
  static const _interval = Duration(seconds: 5);

  final _pageController = PageController(viewportFraction: 0.9);
  int _current = 0;
  Timer? _timer;
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    // Load post-frame (post-auth) — never at provider construction. Mirrors
    // AnnouncementsListScreen to avoid caching a 401 in the long-lived notifier.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(announcementsListProvider.notifier).loadAnnouncements();
    });
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(_interval, (_) {
      if (_paused) {
        _paused = false; // skip one tick after a manual swipe, then resume
        return;
      }
      final count = ref
          .read(announcementsListProvider)
          .announcements
          .take(_maxCards)
          .length;
      if (count <= 1 || !_pageController.hasClients) return;
      final next = (_current + 1) % count;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(announcementsListProvider);
    final cards = state.announcements.take(_maxCards).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(context),
        if (cards.isNotEmpty) ...[
          const SizedBox(height: KizSpacing.sm),
          _carousel(cards),
          const SizedBox(height: KizSpacing.sm),
          _dots(cards.length),
        ],
      ],
    );
  }

  Widget _header(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        KizSpacing.base,
        KizSpacing.base,
        KizSpacing.sm,
        0,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Announcements',
            style: KizFonts.display(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          TextButton(
            key: const ValueKey('qv-see-all'),
            onPressed: () => context.push('/announcements'),
            child: const Text('See all'),
          ),
        ],
      ),
    );
  }

  Widget _carousel(List<Announcement> cards) {
    final loadBytes = ref.read(apiClientProvider).getImage;
    return SizedBox(
      height: 180,
      child: NotificationListener<ScrollStartNotification>(
        onNotification: (n) {
          if (n.dragDetails != null) _paused = true; // human drag only
          return false;
        },
        child: PageView.builder(
          key: const ValueKey('qv-pageview'),
          controller: _pageController,
          itemCount: cards.length,
          onPageChanged: (i) => setState(() => _current = i),
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: KizSpacing.xs),
            child: AnnouncementHeroCard(
              announcement: cards[i],
              loadBytes: loadBytes,
            ),
          ),
        ),
      ),
    );
  }

  Widget _dots(int count) {
    if (count <= 1) return const SizedBox.shrink();
    return Row(
      key: const ValueKey('qv-dots'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          Container(
            width: 7,
            height: 7,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i == _current
                  ? KizColors.primary
                  : KizColors.primary.withValues(alpha: 0.3),
            ),
          ),
      ],
    );
  }
}
