import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/util/geo.dart';
import '../application/directory_provider.dart';
import '../application/location_provider.dart';
import 'widgets/place_card.dart';

/// Browsable grid of directory places with category chips + name search.
class DirectoryGridScreen extends ConsumerWidget {
  const DirectoryGridScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placesAsync = ref.watch(placesProvider);
    final selected = ref.watch(selectedCategoryProvider);
    final query = ref.watch(placeSearchProvider).trim().toLowerCase();
    final location = ref.watch(deviceLocationProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Directory')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search places',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (v) =>
                  ref.read(placeSearchProvider.notifier).state = v,
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _CategoryChip(
                  label: 'All',
                  selected: selected == null,
                  onTap: () =>
                      ref.read(selectedCategoryProvider.notifier).state = null,
                ),
                for (final c in PlaceCategory.values)
                  _CategoryChip(
                    label: c.label,
                    selected: selected == c,
                    onTap: () =>
                        ref.read(selectedCategoryProvider.notifier).state = c,
                  ),
              ],
            ),
          ),
          Expanded(
            child: placesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Failed to load: $e')),
              data: (places) {
                var list = query.isEmpty
                    ? places
                    : places
                        .where((p) => p.name.toLowerCase().contains(query))
                        .toList();
                if (location != null) {
                  list = [...list]..sort((a, b) => distanceKm(
                        location.latitude,
                        location.longitude,
                        a.latitude,
                        a.longitude,
                      ).compareTo(distanceKm(
                        location.latitude,
                        location.longitude,
                        b.latitude,
                        b.longitude,
                      )));
                }
                if (list.isEmpty) {
                  return const Center(child: Text('No places found.'));
                }
                return GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 240,
                    mainAxisExtent: 220,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final p = list[i];
                    final d = location == null
                        ? null
                        : distanceKm(location.latitude, location.longitude,
                            p.latitude, p.longitude);
                    return PlaceCard(
                      place: p,
                      distanceKm: d,
                      onTap: () => context.push('/directory/${p.id}'),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
