import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/theme/kiz_theme.dart';
import '../application/complaints_provider.dart';
import '../application/image_compressor.dart';

/// Maximum number of images allowed per complaint.
const int kMaxComplaintImages = 5;

const Set<String> _allowedExtensions = {'jpg', 'jpeg', 'png'};

/// The assembled result of a [ComplaintForm] submission.
class ComplaintFormResult {
  const ComplaintFormResult({
    required this.description,
    required this.location,
    required this.category,
    required this.newImages,
    required this.removedKeys,
  });

  final String description;
  final String location;
  final ComplaintCategory category;
  final List<ComplaintImageUpload> newImages;
  final List<String> removedKeys;
}

/// A newly-picked, already-compressed image held in the form.
class _PickedImage {
  const _PickedImage({required this.bytes, required this.mime});
  final Uint8List bytes;
  final String mime;
}

/// Shared complaint editor used by both the submit and edit screens.
///
/// Manages description, location, category, and up to five images (a mix of
/// already-stored images, for edit, and newly-picked ones). Newly-picked
/// images are compressed under the 5 MB limit before they are held.
class ComplaintForm extends ConsumerStatefulWidget {
  const ComplaintForm({
    super.key,
    required this.submitLabel,
    required this.isSubmitting,
    required this.onSubmit,
    this.initialDescription = '',
    this.initialLocation = '',
    this.initialCategory = ComplaintCategory.other,
    this.existingImageKeys = const [],
    this.errorMessage,
  });

  final String submitLabel;
  final bool isSubmitting;
  final ValueChanged<ComplaintFormResult> onSubmit;
  final String initialDescription;
  final String initialLocation;
  final ComplaintCategory initialCategory;

  /// Keys of images already stored on the server (edit mode).
  final List<String> existingImageKeys;
  final String? errorMessage;

  @override
  ConsumerState<ComplaintForm> createState() => _ComplaintFormState();
}

class _ComplaintFormState extends ConsumerState<ComplaintForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _descriptionController;
  late final TextEditingController _locationController;
  late ComplaintCategory _category;

  late List<String> _keptKeys;
  final List<_PickedImage> _newImages = [];
  bool _compressing = false;
  String? _imageError;

  @override
  void initState() {
    super.initState();
    _descriptionController =
        TextEditingController(text: widget.initialDescription);
    _locationController = TextEditingController(text: widget.initialLocation);
    _category = widget.initialCategory;
    _keptKeys = List.of(widget.existingImageKeys);
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  int get _imageCount => _keptKeys.length + _newImages.length;

  Future<void> _pickImages(ImageSource source) async {
    final picker = ImagePicker();
    final List<XFile> picked;
    if (source == ImageSource.camera) {
      final one = await picker.pickImage(source: ImageSource.camera);
      picked = one == null ? [] : [one];
    } else {
      picked = await picker.pickMultiImage();
    }
    if (picked.isEmpty) return;

    setState(() {
      _compressing = true;
      _imageError = null;
    });

    try {
      for (final file in picked) {
        if (_imageCount >= kMaxComplaintImages) {
          setState(() => _imageError = 'You can attach up to 5 images.');
          break;
        }
        final ext = file.name.split('.').last.toLowerCase();
        if (!_allowedExtensions.contains(ext)) {
          setState(() => _imageError = 'Only JPEG and PNG images are allowed.');
          continue;
        }
        final raw = await file.readAsBytes();
        try {
          final compressed = await compressUntilUnderLimit(raw);
          setState(() {
            // Compression normalizes to JPEG; PNG bytes that were already
            // small are kept as-is with their original type.
            final mime = compressed.length == raw.length && ext == 'png'
                ? 'image/png'
                : 'image/jpeg';
            _newImages.add(_PickedImage(bytes: compressed, mime: mime));
          });
        } on ImageTooLargeException {
          setState(() =>
              _imageError = 'One image was too large even after compression.');
        }
      }
    } finally {
      if (mounted) setState(() => _compressing = false);
    }
  }

  void _removeExisting(String key) {
    setState(() => _keptKeys = _keptKeys.where((k) => k != key).toList());
  }

  void _removeNew(int index) {
    setState(() => _newImages.removeAt(index));
  }

  void _showSourceSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(context);
                _pickImages(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImages(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _handleSubmit() {
    if (!_formKey.currentState!.validate()) return;
    final removed =
        widget.existingImageKeys.where((k) => !_keptKeys.contains(k)).toList();
    widget.onSubmit(ComplaintFormResult(
      description: _descriptionController.text.trim(),
      location: _locationController.text.trim(),
      category: _category,
      newImages: _newImages
          .map((i) => ComplaintImageUpload(bytes: i.bytes, mimeType: i.mime))
          .toList(),
      removedKeys: removed,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.isSubmitting || _compressing;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.errorMessage != null) ...[
            _ErrorBanner(message: widget.errorMessage!),
            const SizedBox(height: KizSpacing.base),
          ],
          _label('Category'),
          const SizedBox(height: KizSpacing.sm),
          DropdownButtonFormField<ComplaintCategory>(
            initialValue: _category,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.category_outlined),
            ),
            items: [
              for (final c in ComplaintCategory.values)
                DropdownMenuItem(value: c, child: Text(c.label)),
            ],
            onChanged: widget.isSubmitting
                ? null
                : (value) => setState(
                    () => _category = value ?? ComplaintCategory.other),
          ),
          const SizedBox(height: KizSpacing.base),
          _label('Description'),
          const SizedBox(height: KizSpacing.sm),
          TextFormField(
            controller: _descriptionController,
            enabled: !widget.isSubmitting,
            maxLines: 5,
            maxLength: 1000,
            decoration: const InputDecoration(
              hintText: 'Describe the issue in detail...',
              alignLabelWithHint: true,
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Description is required';
              }
              if (value.trim().length > 1000) {
                return 'Description must be 1000 characters or less';
              }
              return null;
            },
          ),
          const SizedBox(height: KizSpacing.base),
          _label('Location'),
          const SizedBox(height: KizSpacing.sm),
          TextFormField(
            controller: _locationController,
            enabled: !widget.isSubmitting,
            maxLength: 200,
            decoration: const InputDecoration(
              hintText: 'e.g. Block A, Level 3, Room 301',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Location is required';
              }
              if (value.trim().length > 200) {
                return 'Location must be 200 characters or less';
              }
              return null;
            },
          ),
          const SizedBox(height: KizSpacing.base),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _label('Photos (Optional)'),
              Text(
                '$_imageCount / $kMaxComplaintImages',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: KizColors.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
          const SizedBox(height: KizSpacing.sm),
          _ImageStrip(
            keptKeys: _keptKeys,
            newImages: _newImages,
            compressing: _compressing,
            canAdd: _imageCount < kMaxComplaintImages && !widget.isSubmitting,
            onAdd: _showSourceSheet,
            onRemoveExisting: widget.isSubmitting ? null : _removeExisting,
            onRemoveNew: widget.isSubmitting ? null : _removeNew,
          ),
          if (_imageError != null) ...[
            const SizedBox(height: KizSpacing.sm),
            Text(
              _imageError!,
              style: GoogleFonts.poppins(fontSize: 12, color: KizColors.error),
            ),
          ],
          const SizedBox(height: KizSpacing.xxl),
          SizedBox(
            height: kMinTouchTarget,
            child: ElevatedButton(
              onPressed: busy ? null : _handleSubmit,
              child: widget.isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: KizColors.onBackground,
                      ),
                    )
                  : Text(widget.submitLabel),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: KizColors.onBackground,
        ),
      );
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(KizSpacing.md),
      decoration: BoxDecoration(
        color: KizColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(KizRadius.input),
        border: Border.all(color: KizColors.error),
      ),
      child: Text(
        message,
        style: GoogleFonts.poppins(fontSize: 14, color: KizColors.error),
      ),
    );
  }
}

/// Horizontal strip of image thumbnails with an add tile.
class _ImageStrip extends ConsumerWidget {
  const _ImageStrip({
    required this.keptKeys,
    required this.newImages,
    required this.compressing,
    required this.canAdd,
    required this.onAdd,
    required this.onRemoveExisting,
    required this.onRemoveNew,
  });

  final List<String> keptKeys;
  final List<_PickedImage> newImages;
  final bool compressing;
  final bool canAdd;
  final VoidCallback onAdd;
  final void Function(String key)? onRemoveExisting;
  final void Function(int index)? onRemoveNew;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 88,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final key in keptKeys)
            _Thumb(
              image: _StoredThumb(imageKey: key),
              onRemove: onRemoveExisting == null
                  ? null
                  : () => onRemoveExisting!(key),
            ),
          for (var i = 0; i < newImages.length; i++)
            _Thumb(
              image: Image.memory(newImages[i].bytes, fit: BoxFit.cover),
              onRemove: onRemoveNew == null ? null : () => onRemoveNew!(i),
            ),
          if (compressing)
            const _AddTile(child: CircularProgressIndicator(strokeWidth: 2))
          else if (canAdd)
            _AddTile(
              onTap: onAdd,
              child:
                  const Icon(Icons.add_a_photo_outlined, color: KizColors.cork),
            ),
        ],
      ),
    );
  }
}

class _StoredThumb extends ConsumerWidget {
  const _StoredThumb({required this.imageKey});
  final String imageKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(complaintImageProvider(imageKey));
    return async.when(
      data: (bytes) => Image.memory(bytes, fit: BoxFit.cover),
      loading: () => const Center(
          child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2))),
      error: (_, __) =>
          const Icon(Icons.broken_image_outlined, color: KizColors.border),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.image, this.onRemove});
  final Widget image;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: KizSpacing.sm),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(KizRadius.input),
            child: SizedBox(width: 80, height: 80, child: image),
          ),
          if (onRemove != null)
            Positioned(
              top: 2,
              right: 2,
              child: GestureDetector(
                onTap: onRemove,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: KizColors.error,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, size: 14, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: KizColors.cork.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(KizRadius.input),
          border: Border.all(color: KizColors.cork.withValues(alpha: 0.5)),
        ),
        child: Center(child: child),
      ),
    );
  }
}
