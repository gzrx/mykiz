import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/kiz_theme.dart';
import '../application/auth_provider.dart';

/// Login screen for student authentication.
///
/// Provides matric number and password fields with KIZ branding.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _matricController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  static const _demoAccounts = <({String id, String name})>[
    (id: 'A123456', name: 'Ahmad'),
    (id: 'A234567', name: 'Siti'),
    (id: 'A345678', name: 'Farah'),
  ];

  @override
  void dispose() {
    _matricController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    await ref.read(authProvider.notifier).login(
          identifier: _matricController.text.trim(),
          password: _passwordController.text,
        );
  }

  void _fillDemo(String id) {
    _matricController.text = id;
    _passwordController.text = 'password123';
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoading = authState.status == AuthStatus.loading;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: KizSpacing.xl,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // App branding
                  Semantics(
                    label: 'MyKIZ logo',
                    image: true,
                    child: ExcludeSemantics(
                      child: Image.asset(
                        'assets/branding/mykiz_logo.png',
                        height: 80,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: KizSpacing.base),
                  Text(
                    'MyKIZ Siswa',
                    textAlign: TextAlign.center,
                    style: KizFonts.display(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: KizSpacing.sm),
                  Text(
                    'Student Portal',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      color: KizColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: KizSpacing.xxl + KizSpacing.base),

                  // Error message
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
                          fontSize: 14,
                          color: KizColors.error,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: KizSpacing.base),
                  ],

                  // Matric Number field
                  TextFormField(
                    key: const Key('matricField'),
                    controller: _matricController,
                    enabled: !isLoading,
                    decoration: const InputDecoration(
                      labelText: 'Matric Number',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter your matric number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: KizSpacing.base),

                  // Password field
                  TextFormField(
                    key: const Key('passwordField'),
                    controller: _passwordController,
                    enabled: !isLoading,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _handleLogin(),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your password';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: KizSpacing.xl),

                  // Login button
                  SizedBox(
                    height: kMinTouchTarget,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : _handleLogin,
                      child: isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: KizColors.onBackground,
                              ),
                            )
                          : const Text('Login'),
                    ),
                  ),
                  const SizedBox(height: KizSpacing.md),
                  Center(
                    child: TextButton(
                      onPressed: isLoading
                          ? null
                          : () => context.go(AppRoutes.register),
                      child: const Text("New here? Create an account"),
                    ),
                  ),
                  const SizedBox(height: KizSpacing.sm),
                  Center(
                    child: PopupMenuButton<String>(
                      tooltip: 'Fill demo credentials',
                      onSelected: _fillDemo,
                      itemBuilder: (context) => [
                        for (final a in _demoAccounts)
                          PopupMenuItem(
                            value: a.id,
                            child: Text('${a.id} — ${a.name}'),
                          ),
                      ],
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.science_outlined, size: 16),
                          SizedBox(width: 4),
                          Text('Demo'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
