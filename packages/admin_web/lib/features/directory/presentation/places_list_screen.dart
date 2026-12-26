import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/refresh/refresh_on_focus.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/directory_provider.dart';

/// Admin catalogue of directory places with search + category filters, an add
/// button, and an include-inactive toggle. Rendered as a grid of image cards
/// (mirrors the student app directory and the admin complaints grid). Cards
/// link to the edit screen.
class PlacesListScreen extends ConsumerStatefulWidget {
  const PlacesListScreen({super.key});

  @override
  ConsumerState<PlacesListScreen> createState() => _PlacesListScreenState();
}

class _PlacesListScreenState extends ConsumerState<PlacesListScreen>
    with RefreshOnFocus<PlacesListScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  String _query = '';
  PlaceCategory? _category;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(placesProvider.notifier).fetch();
    });
  }

  @override
  Future<void> onFocusRefresh() => ref.read(placesProvider.notifier).fetch();

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      setState(() => _query = value.trim().toLowerCase());
    });
  }

  List<Place> _filter(List<Place> places) {
    return places.where((p) {
      if (_category != null && p.category != _category) return false;
      if (_query.isEmpty) return true;
      return p.name.toLowerCase().contains(_query) ||
          p.shortDescription.toLowerCase().contains(_query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(placesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Directory'),
        actions: [
          const Text('Show removed'),
          Switch(
            value: state.includeInactive,
            onChanged: (v) =>
                ref.read(placesProvider.notifier).toggleInactive(v),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: () => context.push('/directory/new'),
            icon: const Icon(Icons.add),
            label: const Text('Add place'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Column(
        children: [
          _Toolbar(
            controller: _searchController,
            query: _query,
            category: _category,
            onSearchChanged: _onSearchChanged,
            onClear: () {
              _searchController.clear();
              setState(() => _query = '');
            },
            onCategory: (c) => setState(() => _category = c),
          ),
          Expanded(child: _buildBody(state)),
        ],
      ),
    );
  }

  Widget _buildBody(PlacesState state) {
    if (state.isLoading && state.places.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.errorMessage != null && state.places.isEmpty) {
      return Center(child: Text(state.errorMessage!));
    }
    if (state.places.isEmpty) {
      return const KizEmptyState(
        icon: Icons.map_outlined,
        title: 'No places yet.',
        message: 'Add a place to build the campus directory.',
      );
    }

    final visible = _filter(state.places);
    if (visible.isEmpty) {
      return const KizEmptyState(
        icon: Icons.search_off_outlined,
        title: 'No places match your filters.',
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(KizSpacing.base),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 340,
        mainAxisExtent: 300,
        crossAxisSpacing: KizSpacing.base,
        mainAxisSpacing: KizSpacing.base,
      ),
      itemCount: visible.length,
      itemBuilder: (context, i) {
        final p = visible[i];
        return _PlaceGridCard(
          place: p,
          onTap: () => context.push('/directory/${p.id}'),
        );
      },
    );
  }
}

/// Search field + category chips.
class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.controller,
    required this.query,
    required this.category,
    required this.onSearchChanged,
    required this.onClear,
    required this.onCategory,
  });

  final TextEditingController controller;
  final String query;
  final PlaceCategory? category;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClear;
  final ValueChanged<PlaceCategory?> onCategory;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(KizSpacing.base),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: KizColors.border)),
      ),
      child: Wrap(
        spacing: KizSpacing.base,
        runSpacing: KizSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 280,
            child: TextField(
              controller: controller,
              onChanged: onSearchChanged,
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Search name or description',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: onClear,
                      ),
              ),
            ),
          ),
          ChoiceChip(
            label: const Text('All'),
            selected: category == null,
            onSelected: (_) => onCategory(null),
          ),
          for (final c in PlaceCategory.values)
            ChoiceChip(
              label: Text(c.label),
              selected: category == c,
              onSelected: (_) => onCategory(c),
            ),
        ],
      ),
    );
  }
}

/// A grid card for a directory place: cover thumbnail, name, category, and
/// short description. Dims and badges soft-removed places.
class _PlaceGridCard extends StatelessWidget {
  const _PlaceGridCard({required this.place, required this.onTap});

  final Place place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Opacity(
      opacity: place.isActive ? 1 : 0.55,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(KizRadius.card),
        child: Container(
          decoration: BoxDecoration(
            color: KizColors.surface,
            borderRadius: BorderRadius.circular(KizRadius.card),
            border: Border.all(color: KizColors.cardBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 150,
                width: double.infinity,
                child: KizNetworkImage(
                  objectKey: place.coverObjectKey,
                  placeholderIcon: Icons.place_outlined,
                  overlay: place.isActive
                      ? null
                      : const Align(
                          alignment: Alignment.topRight,
                          child: Padding(
                            padding: EdgeInsets.all(KizSpacing.sm),
                            child: Chip(
                              label: Text('Removed'),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(KizSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name,
                      style: theme.textTheme.labelLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: KizSpacing.xs),
                    Row(
                      children: [
                        Icon(Icons.category_outlined,
                            size: 14,
                            color: KizColors.onSurface.withValues(alpha: 0.6)),
                        const SizedBox(width: KizSpacing.xs),
                        Text(
                          place.category.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: KizColors.onSurface.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: KizSpacing.sm),
                    Text(
                      place.shortDescription,
                      style: theme.textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
