import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/kiz_avatar.dart';
import '../../complaints/application/image_compressor.dart';
import '../application/auth_provider.dart';

/// Student self-registration screen.
///
/// Collects the minimum required fields (matric, name, email, password) plus
/// an optional profile photo. Everything else is completed later in Profile.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _matricController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;

  static final _matricPattern = RegExp(r'^[A-Za-z]\d+$');
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static const _allowedExtensions = {'jpg', 'jpeg', 'png'};

  Uint8List? _photoBytes;
  String _photoMime = 'image/jpeg';
  String? _photoError;

  @override
  void dispose() {
    _matricController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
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

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    await ref.read(authProvider.notifier).register(
          identifier: _matricController.text.trim(),
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          photo: _photoBytes == null
              ? null
              : ProfilePhotoUpload(bytes: _photoBytes!, mimeType: _photoMime),
        );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoading = authState.status == AuthStatus.loading;

    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: KizSpacing.xl),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: KizSpacing.lg),
                  Text(
                    'Join MyKIZ',
                    textAlign: TextAlign.center,
                    style: KizFonts.display(
                        fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: KizSpacing.xs),
                  Text(
                    'Register with your UKM matric number',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                        fontSize: 14, color: KizColors.onSurface),
                  ),
                  const SizedBox(height: KizSpacing.lg),

                  // Photo picker
                  Center(
                    child: GestureDetector(
                      onTap: isLoading ? null : _pickPhoto,
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          _photoBytes == null
                              ? KizAvatar(
                                  initials: _nameController.text.isEmpty
                                      ? '?'
                                      : _nameController.text
                                          .trim()[0]
                                          .toUpperCase(),
                                  size: 84,
                                  fontSize: 30)
                              : CircleAvatar(
                                  radius: 42,
                                  backgroundImage: MemoryImage(_photoBytes!),
                                ),
                          const CircleAvatar(
                            radius: 14,
                            backgroundColor: KizColors.cork,
                            child: Icon(Icons.camera_alt,
                                size: 15, color: Colors.black87),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_photoError != null) ...[
                    const SizedBox(height: KizSpacing.sm),
                    Text(_photoError!,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                            fontSize: 12, color: KizColors.error)),
                  ],
                  const SizedBox(height: KizSpacing.lg),

                  if (authState.errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(KizSpacing.md),
                      decoration: BoxDecoration(
                        color: KizColors.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(KizRadius.input),
                        border: Border.all(color: KizColors.error),
                      ),
                      child: Text(
                        authState.errorMessage!,
                        style: GoogleFonts.poppins(
                            fontSize: 14, color: KizColors.error),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: KizSpacing.base),
                  ],

                  TextFormField(
                    controller: _matricController,
                    enabled: !isLoading,
                    decoration: const InputDecoration(
                      labelText: 'Matric Number',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      final value = v?.trim() ?? '';
                      if (value.isEmpty) return 'Please enter your matric number';
                      if (!_matricPattern.hasMatch(value)) {
                        return 'Format: a letter then digits (e.g. A123456)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: KizSpacing.base),

                  TextFormField(
                    controller: _nameController,
                    enabled: !isLoading,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please enter your name'
                        : null,
                  ),
                  const SizedBox(height: KizSpacing.base),

                  TextFormField(
                    controller: _emailController,
                    enabled: !isLoading,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      final value = v?.trim() ?? '';
                      if (value.isEmpty) return 'Please enter your email';
                      if (!_emailPattern.hasMatch(value)) {
                        return 'Please enter a valid email address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: KizSpacing.base),

                  TextFormField(
                    controller: _passwordController,
                    enabled: !isLoading,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                        onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Please enter a password';
                      if (v.length < 8) {
                        return 'Password must be at least 8 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: KizSpacing.base),

                  TextFormField(
                    controller: _confirmController,
                    enabled: !isLoading,
                    obscureText: _obscurePassword,
                    decoration: const InputDecoration(
                      labelText: 'Confirm Password',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _handleRegister(),
                    validator: (v) => v != _passwordController.text
                        ? 'Passwords do not match'
                        : null,
                  ),
                  const SizedBox(height: KizSpacing.xl),

                  SizedBox(
                    height: kMinTouchTarget,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : _handleRegister,
                      child: isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: KizColors.onBackground,
                              ),
                            )
                          : const Text('Create account'),
                    ),
                  ),
                  const SizedBox(height: KizSpacing.md),
                  Center(
                    child: TextButton(
                      onPressed: isLoading
                          ? null
                          : () => context.go(AppRoutes.login),
                      child: const Text('Already have an account? Log in'),
                    ),
                  ),
                  const SizedBox(height: KizSpacing.lg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
