import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/kiz_theme.dart';

/// One ordered image slot in the form: an existing stored key or a new file.
class AnnouncementImageSlotModel {
  AnnouncementImageSlotModel.existing(this.existingKey)
      : bytes = null,
        mimeType = null;
  AnnouncementImageSlotModel.newFile(this.bytes, this.mimeType)
      : existingKey = null;

  final String? existingKey;
  final Uint8List? bytes;
  final String? mimeType;

  bool get isExisting => existingKey != null;
}

/// Holds the ordered image slots for an announcement form.
class AnnouncementImageController extends ChangeNotifier {
  final List<AnnouncementImageSlotModel> slots = [];
  static const maxImages = 10;

  void initFromKeys(List<String> keys) {
    slots
      ..clear()
      ..addAll(keys.map(AnnouncementImageSlotModel.existing));
    notifyListeners();
  }

  bool get isFull => slots.length >= maxImages;

  void addNew(Uint8List bytes, String mimeType) {
    if (isFull) return;
    slots.add(AnnouncementImageSlotModel.newFile(bytes, mimeType));
    notifyListeners();
  }

  void removeAt(int index) {
    slots.removeAt(index);
    notifyListeners();
  }

  void reorder(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    slots.insert(newIndex, slots.removeAt(oldIndex));
    notifyListeners();
  }

  /// Builds the api_client manifest (for update) from the current order.
  List<AnnouncementImageRef> toRefs() => [
        for (final s in slots)
          if (s.isExisting)
            AnnouncementImageRef.existing(s.existingKey!)
          else
            AnnouncementImageRef.newFile(
              AnnouncementImageUpload(bytes: s.bytes!, mimeType: s.mimeType!),
            ),
      ];

  /// Builds the create-image list (new files only, in order).
  List<AnnouncementImageUpload> toUploads() => [
        for (final s in slots)
          if (!s.isExisting)
            AnnouncementImageUpload(bytes: s.bytes!, mimeType: s.mimeType!),
      ];
}

/// A picked file result (bytes + mime) returned by the picker callback.
typedef PickedImage = ({Uint8List bytes, String mimeType});

/// Horizontal reorderable image manager with add/remove.
class AnnouncementImageManager extends StatefulWidget {
  const AnnouncementImageManager({
    super.key,
    required this.controller,
    required this.loadBytes,
    required this.pickFiles,
    this.enabled = true,
  });

  final AnnouncementImageController controller;

  /// Loads bytes for an existing key (authenticated).
  final Future<Uint8List> Function(String key) loadBytes;

  /// Opens the OS picker and returns already-compressed files.
  final Future<List<PickedImage>> Function() pickFiles;
  final bool enabled;

  @override
  State<AnnouncementImageManager> createState() =>
      _AnnouncementImageManagerState();
}

class _AnnouncementImageManagerState extends State<AnnouncementImageManager> {
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final slots = widget.controller.slots;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Images (${slots.length}/${AnnouncementImageController.maxImages})',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: (!widget.enabled || widget.controller.isFull)
                      ? null
                      : _onAdd,
                  icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                  label: const Text('Add images'),
                ),
              ],
            ),
            const SizedBox(height: KizSpacing.sm),
            if (slots.isNotEmpty)
              SizedBox(
                height: 116,
                child: ReorderableListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: slots.length,
                  onReorder: widget.controller.reorder,
                  itemBuilder: (context, i) =>
                      _thumb(slots[i], i, key: ValueKey('img_$i')),
                ),
              )
            else
              Text(
                'No images attached.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: KizColors.onSurface.withValues(alpha: 0.6),
                    ),
              ),
          ],
        );
      },
    );
  }

  Widget _thumb(
    AnnouncementImageSlotModel slot,
    int index, {
    required Key key,
  }) {
    final preview = slot.isExisting
        ? FutureBuilder<Uint8List>(
            future: widget.loadBytes(slot.existingKey!),
            builder: (c, snap) => snap.hasData
                ? Image.memory(snap.data!, fit: BoxFit.cover)
                : const ColoredBox(color: Colors.black12),
          )
        : Image.memory(slot.bytes!, fit: BoxFit.cover);

    return Padding(
      key: key,
      padding: const EdgeInsets.only(right: KizSpacing.sm),
      child: Stack(
        children: [
          SizedBox(
            width: 100,
            height: 100,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: preview,
            ),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: GestureDetector(
              onTap: widget.enabled
                  ? () => widget.controller.removeAt(index)
                  : null,
              child: const CircleAvatar(
                radius: 12,
                backgroundColor: Colors.black54,
                child: Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onAdd() async {
    final picked = await widget.pickFiles();
    for (final p in picked) {
      if (widget.controller.isFull) break;
      widget.controller.addNew(p.bytes, p.mimeType);
    }
  }
}
