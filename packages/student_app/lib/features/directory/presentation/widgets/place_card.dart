import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../../data/directory_repository.dart';

/// Grid tile: cover image, name, short description, optional distance badge.
class PlaceCard extends ConsumerWidget {
  const PlaceCard({super.key, required this.place, this.distanceKm, this.onTap});

  final Place place;
  final double? distanceKm;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 10,
              child: _Cover(objectKey: place.coverObjectKey),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          place.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                      if (distanceKm != null)
                        Text(
                          '${distanceKm!.toStringAsFixed(1)} km',
                          style: theme.textTheme.labelSmall,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    place.shortDescription,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Cover extends ConsumerWidget {
  const _Cover({this.objectKey});
  final String? objectKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (objectKey == null) {
      return Container(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Icon(Icons.place_outlined, size: 40),
      );
    }
    return FutureBuilder<Uint8List>(
      future: ref.read(directoryRepositoryProvider).getImage(objectKey!),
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
