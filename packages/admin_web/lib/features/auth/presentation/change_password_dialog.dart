import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/kiz_theme.dart';
import '../application/change_password_form_state.dart';
import '../data/auth_repository.dart';

/// Shows the admin change-password modal dialog.
Future<void> showChangePasswordDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const Dialog(child: ChangePasswordDialog()),
  );
}

/// Modal change-password form for admin web. Session is kept on success.
class ChangePasswordDialog extends ConsumerStatefulWidget {
  const ChangePasswordDialog({super.key});

  @override
  ConsumerState<ChangePasswordDialog> createState() =>
      _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends ConsumerState<ChangePasswordDialog> {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _submitting = false;
  String? _currentServerError;
  String? _formError;

  ChangePasswordFormState get _state => ChangePasswordFormState(
        current: _current.text,
        newPassword: _new.text,
        confirm: _confirm.text,
      );

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_state.canSubmit || _submitting) return;
    setState(() {
      _submitting = true;
      _currentServerError = null;
      _formError = null;
    });
    try {
      await ref.read(apiClientProvider).changePassword(
            oldPassword: _current.text,
            newPassword: _new.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password changed')),
      );
    } on ForbiddenException {
      setState(() => _currentServerError = 'Current password is incorrect.');
    } on ApiException catch (e) {
      setState(() => _formError = e.message);
    } catch (_) {
      setState(() => _formError = 'An unexpected error occurred.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _state;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Padding(
        padding: const EdgeInsets.all(KizSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Change password',
                style: KizFonts.display(
                    fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: KizSpacing.base),
            if (_formError != null) ...[
              Container(
                padding: const EdgeInsets.all(KizSpacing.md),
                decoration: BoxDecoration(
                  color: KizColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: KizColors.error),
                ),
                child: Text(_formError!,
                    style: const TextStyle(color: KizColors.error)),
              ),
              const SizedBox(height: KizSpacing.base),
            ],
            _field(
              key: 'cp-current',
              controller: _current,
              label: 'Current password',
              obscure: _obscureCurrent,
              onToggle: () =>
                  setState(() => _obscureCurrent = !_obscureCurrent),
              errorText: _currentServerError ??
                  (_current.text.isEmpty ? null : s.currentError),
            ),
            const SizedBox(height: KizSpacing.base),
            _field(
              key: 'cp-new',
              controller: _new,
              label: 'New password',
              obscure: _obscureNew,
              onToggle: () => setState(() => _obscureNew = !_obscureNew),
              helperText: 'At least 8 characters',
              errorText: _new.text.isEmpty ? null : s.newError,
            ),
            const SizedBox(height: KizSpacing.base),
            _field(
              key: 'cp-confirm',
              controller: _confirm,
              label: 'Confirm new password',
              obscure: _obscureConfirm,
              onToggle: () =>
                  setState(() => _obscureConfirm = !_obscureConfirm),
              errorText: _confirm.text.isEmpty ? null : s.confirmError,
            ),
            const SizedBox(height: KizSpacing.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed:
                      _submitting ? null : () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: KizSpacing.sm),
                SizedBox(
                  height: KizTheme.minTouchTarget,
                  child: ElevatedButton(
                    onPressed: s.canSubmit && !_submitting ? _submit : null,
                    child: _submitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: KizColors.onBackground),
                          )
                        : const Text('Change password'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required String key,
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback onToggle,
    String? helperText,
    String? errorText,
  }) {
    return TextFormField(
      key: Key(key),
      controller: controller,
      obscureText: obscure,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        helperText: helperText,
        errorText: errorText,
        suffixIcon: IconButton(
          icon: Icon(obscure
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined),
          onPressed: onToggle,
        ),
      ),
    );
  }
}
