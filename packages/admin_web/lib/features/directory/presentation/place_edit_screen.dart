import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/theme/kiz_theme.dart';
import '../../../core/util/nav.dart';
import '../application/directory_provider.dart';
import '../data/directory_repository.dart';
import 'widgets/location_picker.dart';

/// Create (placeId == null) or edit a directory place.
class PlaceEditScreen extends ConsumerStatefulWidget {
  const PlaceEditScreen({super.key, required this.placeId});
  final String? placeId;

  @override
  ConsumerState<PlaceEditScreen> createState() => _PlaceEditScreenState();
}

class _PlaceEditScreenState extends ConsumerState<PlaceEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _short = TextEditingController();
  final _full = TextEditingController();
  final _hours = TextEditingController();
  final _phone = TextEditingController();
  final _website = TextEditingController();
  final _amenityInput = TextEditingController();

  PlaceCategory _category = PlaceCategory.services;
  final List<String> _amenities = [];
  LatLng _location = const LatLng(2.9297, 101.7776); // UKM Bangi default
  Place? _existing;
  bool _loading = false;
  bool _saving = false;

  bool get _isEdit => widget.placeId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final place =
        await ref.read(directoryRepositoryProvider).getPlace(widget.placeId!);
    setState(() {
      _existing = place;
      _name.text = place.name;
      _short.text = place.shortDescription;
      _full.text = place.fullDescription;
      _hours.text = place.openingHours ?? '';
      _phone.text = place.contactPhone ?? '';
      _website.text = place.contactWebsite ?? '';
      _category = place.category;
      _amenities
        ..clear()
        ..addAll(place.amenities);
      _location = LatLng(place.latitude, place.longitude);
      _loading = false;
    });
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _short,
      _full,
      _hours,
      _phone,
      _website,
      _amenityInput,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = ref.read(directoryRepositoryProvider);
    try {
      String? nn(TextEditingController c) =>
          c.text.trim().isEmpty ? null : c.text.trim();
      if (_isEdit) {
        await repo.updatePlace(
          widget.placeId!,
          name: _name.text.trim(),
          category: _category,
          shortDescription: _short.text.trim(),
          fullDescription: _full.text.trim(),
          amenities: _amenities,
          openingHours: nn(_hours),
          contactPhone: nn(_phone),
          contactWebsite: nn(_website),
          latitude: _location.latitude,
          longitude: _location.longitude,
        );
      } else {
        await repo.createPlace(
          name: _name.text.trim(),
          category: _category,
          shortDescription: _short.text.trim(),
          fullDescription: _full.text.trim(),
          amenities: _amenities,
          openingHours: nn(_hours),
          contactPhone: nn(_phone),
          contactWebsite: nn(_website),
          latitude: _location.latitude,
          longitude: _location.longitude,
        );
      }
      await ref.read(placesProvider.notifier).fetch();
      if (mounted) context.go('/directory');
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addImage({required bool asCover}) async {
    if (!_isEdit) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Save the place first, then add photos.')),
      );
      return;
    }
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    final mime = picked.mimeType ??
        (picked.name.toLowerCase().endsWith('.png')
            ? 'image/png'
            : 'image/jpeg');
    await ref.read(directoryRepositoryProvider).addImage(
          widget.placeId!,
          PlaceImageUpload(bytes: Uint8List.fromList(bytes), mimeType: mime),
          asCover: asCover,
        );
    await _load();
  }

  Future<void> _removeImage(String imageId) async {
    await ref
        .read(directoryRepositoryProvider)
        .removeImage(widget.placeId!, imageId);
    await _load();
  }

  Future<void> _toggleRemoved() async {
    final notifier = ref.read(placesProvider.notifier);
    if (_existing!.isActive) {
      await notifier.softRemove(widget.placeId!);
    } else {
      await notifier.restore(widget.placeId!);
    }
    if (mounted) context.go('/directory');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit place' : 'Add place'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.backOr('/directory'),
        ),
        actions: [
          if (_isEdit)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: OutlinedButton.icon(
                onPressed: _toggleRemoved,
                style: OutlinedButton.styleFrom(
                  foregroundColor: KizColors.background,
                  side: const BorderSide(color: KizColors.background),
                ),
                icon: Icon(
                  _existing!.isActive ? Icons.delete_outline : Icons.restore,
                  size: 18,
                ),
                label: Text(_existing!.isActive ? 'Remove' : 'Restore'),
              ),
            ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<PlaceCategory>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    for (final c in PlaceCategory.values)
                      DropdownMenuItem(value: c, child: Text(c.label)),
                  ],
                  onChanged: (v) => setState(() => _category = v!),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _short,
                  decoration:
                      const InputDecoration(labelText: 'Short description'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _full,
                  minLines: 3,
                  maxLines: 8,
                  decoration:
                      const InputDecoration(labelText: 'Full description'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                Text('Amenities',
                    style: Theme.of(context).textTheme.titleSmall),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final a in _amenities)
                      Chip(
                        label: Text(a),
                        onDeleted: () => setState(() => _amenities.remove(a)),
                      ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _amenityInput,
                        decoration:
                            const InputDecoration(labelText: 'Add amenity'),
                        onSubmitted: (_) => _addAmenity(),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add),
                      onPressed: _addAmenity,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _hours,
                  decoration:
                      const InputDecoration(labelText: 'Opening hours'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  decoration:
                      const InputDecoration(labelText: 'Contact phone'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _website,
                  decoration: const InputDecoration(labelText: 'Website'),
                ),
                const SizedBox(height: 20),
                Text('Location (tap map to set pin)',
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                LocationPicker(
                  initial: _location,
                  onChanged: (p) => setState(() => _location = p),
                ),
                const SizedBox(height: 8),
                Text('Lat: ${_location.latitude.toStringAsFixed(5)}, '
                    'Lng: ${_location.longitude.toStringAsFixed(5)}'),
                const SizedBox(height: 20),
                Text('Photos', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                _PhotoManager(
                  place: _existing,
                  onAdd: () => _addImage(asCover: false),
                  onAddCover: () => _addImage(asCover: true),
                  onRemove: _removeImage,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _addAmenity() {
    final v = _amenityInput.text.trim();
    if (v.isEmpty) return;
    setState(() {
      if (!_amenities.contains(v)) _amenities.add(v);
      _amenityInput.clear();
    });
  }
}

/// Thumbnails of existing gallery images with add/remove controls.
class _PhotoManager extends ConsumerWidget {
  const _PhotoManager({
    required this.place,
    required this.onAdd,
    required this.onAddCover,
    required this.onRemove,
  });

  final Place? place;
  final VoidCallback onAdd;
  final VoidCallback onAddCover;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final img in place?.images ?? const <PlaceImageRef>[])
              _Thumb(
                objectKey: img.objectKey,
                isCover: img.objectKey == place?.coverObjectKey,
                onRemove: () => onRemove(img.id),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_a_photo),
              label: const Text('Add photo'),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: onAddCover,
              icon: const Icon(Icons.star),
              label: const Text('Add as cover'),
            ),
          ],
        ),
      ],
    );
  }
}

class _Thumb extends ConsumerWidget {
  const _Thumb({
    required this.objectKey,
    required this.isCover,
    required this.onRemove,
  });
  final String objectKey;
  final bool isCover;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: 120,
      height: 120,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: FutureBuilder<Uint8List>(
              future: ref.read(directoryRepositoryProvider).getImage(objectKey),
              builder: (context, snap) => snap.hasData
                  ? Image.memory(snap.data!, fit: BoxFit.cover)
                  : const ColoredBox(color: Colors.black12),
            ),
          ),
          if (isCover)
            const Positioned(
              left: 4,
              top: 4,
              child: Icon(Icons.star, color: Colors.amber, size: 20),
            ),
          Positioned(
            right: 0,
            top: 0,
            child: IconButton(
              icon: const Icon(Icons.cancel, color: Colors.white),
              onPressed: onRemove,
            ),
          ),
        ],
      ),
    );
  }
}
