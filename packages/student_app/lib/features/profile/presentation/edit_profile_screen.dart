import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/kiz_avatar.dart';
import '../../auth/application/auth_provider.dart';
import '../../complaints/application/image_compressor.dart';
import '../application/profile_provider.dart';

/// Edit the student's own profile. Personal + studies fields are editable;
/// accommodation is derived and shown read-only on the profile page.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _nationality = TextEditingController();
  final _idDocument = TextEditingController();
  final _studyYear = TextEditingController();
  final _studySemester = TextEditingController();

  static const _levels = [
    'foundation',
    'diploma',
    'undergraduate',
    'postgraduate'
  ];
  static const _docTypes = ['nric', 'passport'];
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static const _allowedExtensions = {'jpg', 'jpeg', 'png'};

  String? _idDocumentType;
  String? _faculty;
  String? _programme;
  String? _studyLevel;

  Uint8List? _photoBytes;
  String _photoMime = 'image/jpeg';
  String? _photoError;

  bool _initialized = false;
  bool _saving = false;
  String? _saveError;

  void _seedFrom(StudentProfile p) {
    _name.text = p.name;
    _email.text = p.email;
    _phone.text = p.phone ?? '';
    _nationality.text = p.nationality ?? '';
    _idDocument.text = p.idDocument ?? '';
    _idDocumentType = p.idDocumentType;
    _faculty = p.faculty;
    _programme = p.programme;
    _studyLevel = p.studyLevel;
    _studyYear.text = p.studyYear?.toString() ?? '';
    _studySemester.text = p.studySemester?.toString() ?? '';
    _initialized = true;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _nationality.dispose();
    _idDocument.dispose();
    _studyYear.dispose();
    _studySemester.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return;
    final ext = file.name.split('.').last.toLowerCase();
    if (!_allowedExtensions.contains(ext)) {
      setState(() => _photoError = 'Only JPEG and PNG images are allowed.');
      return;
    }
    final raw = await file.readAsBytes();
    try {
      final compressed = await compressUntilUnderLimit(raw);
      setState(() {
        _photoBytes = compressed;
        _photoMime = compressed.length == raw.length && ext == 'png'
            ? 'image/png'
            : 'image/jpeg';
        _photoError = null;
      });
    } on ImageTooLargeException {
      setState(() => _photoError = 'Image was too large even after compression.');
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      await api.updateMyProfile(
        name: _name.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        nationality: _nationality.text.trim(),
        idDocument: _idDocument.text.trim(),
        idDocumentType: _idDocumentType,
        faculty: _faculty,
        programme: _programme,
        studyLevel: _studyLevel,
        studyYear: int.tryParse(_studyYear.text.trim()),
        studySemester: int.tryParse(_studySemester.text.trim()),
        photo: _photoBytes == null
            ? null
            : ProfilePhotoUpload(bytes: _photoBytes!, mimeType: _photoMime),
      );
      ref.invalidate(myProfileProvider);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(() => _saveError = e.message);
    } catch (_) {
      setState(() => _saveError = 'An unexpected error occurred.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(myProfileProvider);
    final facultiesAsync = ref.watch(facultiesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: SafeArea(
        child: profileAsync.when(
          data: (p) {
            if (!_initialized) _seedFrom(p);
            return _form(facultiesAsync);
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) =>
              const Center(child: Text('Could not load your profile.')),
        ),
      ),
    );
  }

  Widget _form(AsyncValue<List<Faculty>> facultiesAsync) {
    final faculties = facultiesAsync.valueOrNull ?? const <Faculty>[];
    final programmes = _faculty == null
        ? <Programme>[]
        : faculties
            .where((f) => f.name == _faculty)
            .expand((f) => f.programmes)
            .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(KizSpacing.base),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: KizSpacing.sm),
            Center(child: _photoPicker()),
            if (_photoError != null) ...[
              const SizedBox(height: KizSpacing.sm),
              Text(_photoError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: KizColors.error, fontSize: 12)),
            ],
            const SizedBox(height: KizSpacing.lg),

            if (_saveError != null) ...[
              Container(
                padding: const EdgeInsets.all(KizSpacing.md),
                decoration: BoxDecoration(
                  color: KizColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(KizRadius.input),
                  border: Border.all(color: KizColors.error),
                ),
                child: Text(_saveError!,
                    style: const TextStyle(color: KizColors.error)),
              ),
              const SizedBox(height: KizSpacing.base),
            ],

            _label('Personal'),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Full Name'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Name is required' : null,
            ),
            const SizedBox(height: KizSpacing.base),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
              validator: (v) {
                final value = v?.trim() ?? '';
                if (value.isEmpty) return 'Email is required';
                if (!_emailPattern.hasMatch(value)) return 'Invalid email';
                return null;
              },
            ),
            const SizedBox(height: KizSpacing.base),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
            const SizedBox(height: KizSpacing.base),
            TextFormField(
              controller: _nationality,
              decoration: const InputDecoration(labelText: 'Nationality'),
            ),
            const SizedBox(height: KizSpacing.base),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    value: _idDocumentType,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'ID Type'),
                    items: [
                      for (final t in _docTypes)
                        DropdownMenuItem(
                            value: t,
                            child: Text(t == 'nric' ? 'NRIC' : 'Passport')),
                    ],
                    onChanged: (v) => setState(() => _idDocumentType = v),
                  ),
                ),
                const SizedBox(width: KizSpacing.md),
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _idDocument,
                    decoration:
                        const InputDecoration(labelText: 'NRIC / Passport No.'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: KizSpacing.lg),

            _label('Studies'),
            DropdownButtonFormField<String>(
              value: _faculty,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Faculty'),
              items: [
                // Keep any previously-stored value selectable even if it isn't
                // in the reference list (e.g. legacy data), so the dropdown
                // always has exactly one item matching `value` and can't assert.
                if (_faculty != null &&
                    !faculties.any((f) => f.name == _faculty))
                  DropdownMenuItem(value: _faculty, child: Text(_faculty!)),
                for (final f in faculties)
                  DropdownMenuItem(value: f.name, child: Text(f.name)),
              ],
              onChanged: (v) => setState(() {
                _faculty = v;
                _programme = null; // reset dependent selection
              }),
            ),
            const SizedBox(height: KizSpacing.base),
            DropdownButtonFormField<String>(
              value: _programme,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Programme',
                helperText:
                    _faculty == null ? 'Select a faculty first' : null,
              ),
              items: [
                if (_programme != null &&
                    !programmes.any((p) => p.name == _programme))
                  DropdownMenuItem(value: _programme, child: Text(_programme!)),
                for (final p in programmes)
                  DropdownMenuItem(value: p.name, child: Text(p.name)),
              ],
              onChanged: programmes.isEmpty
                  ? null
                  : (v) => setState(() => _programme = v),
            ),
            const SizedBox(height: KizSpacing.base),
            DropdownButtonFormField<String>(
              value: _studyLevel,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Level'),
              items: [
                for (final l in _levels)
                  DropdownMenuItem(
                      value: l,
                      child: Text(l[0].toUpperCase() + l.substring(1))),
              ],
              onChanged: (v) => setState(() => _studyLevel = v),
            ),
            const SizedBox(height: KizSpacing.base),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _studyYear,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Year'),
                  ),
                ),
                const SizedBox(width: KizSpacing.md),
                Expanded(
                  child: TextFormField(
                    controller: _studySemester,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Semester'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: KizSpacing.xl),

            SizedBox(
              height: kMinTouchTarget,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: KizColors.onBackground),
                      )
                    : const Text('Save changes'),
              ),
            ),
            const SizedBox(height: KizSpacing.lg),
          ],
        ),
      ),
    );
  }

  Widget _photoPicker() {
    return GestureDetector(
      onTap: _saving ? null : _pickPhoto,
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          _photoBytes != null
              ? CircleAvatar(radius: 42, backgroundImage: MemoryImage(_photoBytes!))
              : _existingPhoto(),
          const CircleAvatar(
            radius: 14,
            backgroundColor: KizColors.cork,
            child: Icon(Icons.camera_alt, size: 15, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  Widget _existingPhoto() {
    final key = ref.watch(myProfileProvider).valueOrNull?.photoKey;
    if (key == null || key.isEmpty) {
      final initials =
          _name.text.trim().isEmpty ? '?' : _name.text.trim()[0].toUpperCase();
      return KizAvatar(initials: initials, size: 84, fontSize: 30);
    }
    final bytesAsync = ref.watch(profileImageProvider(key));
    return bytesAsync.when(
      data: (bytes) =>
          CircleAvatar(radius: 42, backgroundImage: MemoryImage(bytes)),
      loading: () => const SizedBox(
          width: 84, height: 84, child: Center(child: CircularProgressIndicator())),
      error: (_, __) => KizAvatar(initials: '?', size: 84, fontSize: 30),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: KizSpacing.sm),
        child: Text(text,
            style: KizFonts.display(fontSize: 16, fontWeight: FontWeight.w700)),
      );
}
