import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_core/shared_core.dart';
import 'package:url_launcher/url_launcher.dart';

import '../application/directory_provider.dart';
import '../application/location_provider.dart';
import '../data/directory_repository.dart';

/// Full detail for one place: gallery, description, amenities, contact, map,
/// and external directions (Google Maps / Waze).
class PlaceDetailScreen extends ConsumerWidget {
  const PlaceDetailScreen({super.key, required this.placeId});

  final String placeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placeAsync = ref.watch(placeDetailProvider(placeId));
    return Scaffold(
      appBar: AppBar(title: const Text('Place')),
      body: placeAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Failed to load: $e')),
        data: (place) => _Detail(place: place),
      ),
    );
  }
}

class _Detail extends ConsumerWidget {
  const _Detail({required this.place});
  final Place place;

  Future<void> _open(BuildContext context, Uri uri) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open navigation app.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final me = ref.watch(deviceLocationProvider).valueOrNull;
    final target = LatLng(place.latitude, place.longitude);
    final keys = [
      if (place.coverObjectKey != null) place.coverObjectKey!,
      ...place.images
          .map((i) => i.objectKey)
          .where((k) => k != place.coverObjectKey),
    ];

    return ListView(
      children: [
        if (keys.isNotEmpty)
          SizedBox(
            height: 220,
            child: PageView(
              children: [
                for (final k in keys) _GalleryImage(objectKey: k),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(place.name, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(place.category.label, style: theme.textTheme.labelMedium),
              const SizedBox(height: 12),
              Text(place.fullDescription, style: theme.textTheme.bodyMedium),
              if (place.amenities.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Amenities', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final a in place.amenities) Chip(label: Text(a)),
                  ],
                ),
              ],
              if (place.openingHours != null) ...[
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule),
                  title: Text(place.openingHours!),
                ),
              ],
              if (place.contactPhone != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.phone),
                  title: Text(place.contactPhone!),
                  onTap: () =>
                      _open(context, Uri.parse('tel:${place.contactPhone}')),
                ),
              if (place.contactWebsite != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.language),
                  title: Text(place.contactWebsite!),
                  onTap: () => _open(context, Uri.parse(place.contactWebsite!)),
                ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 220,
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: target,
                      initialZoom: 15,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'my.edu.ukm.mykiz',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: target,
                            width: 40,
                            height: 40,
                            child: const Icon(Icons.location_on,
                                color: Colors.red, size: 40),
                          ),
                          if (me != null)
                            Marker(
                              point: me,
                              width: 18,
                              height: 18,
                              child: const DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.blue,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.map),
                      label: const Text('Google Maps'),
                      onPressed: () => _open(
                        context,
                        Uri.parse(
                          'https://www.google.com/maps/dir/?api=1'
                          '&destination=${place.latitude},${place.longitude}',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.navigation),
                      label: const Text('Waze'),
                      onPressed: () => _open(
                        context,
                        Uri.parse(
                          'https://waze.com/ul?ll=${place.latitude},'
                          '${place.longitude}&navigate=yes',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GalleryImage extends ConsumerWidget {
  const _GalleryImage({required this.objectKey});
  final String objectKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<Uint8List>(
      future: ref.read(directoryRepositoryProvider).getImage(objectKey),
      builder: (context, snap) {
        if (snap.hasData) {
          return Image.memory(snap.data!, fit: BoxFit.cover);
        }
        return Container(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
        );
      },
    );
  }
}
