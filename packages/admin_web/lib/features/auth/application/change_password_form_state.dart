/// Immutable, pure validation state for the change-password form.
///
/// No Flutter dependencies so it is unit-testable. Mirrors the backend rules:
/// new password ≥ 8 chars, must differ from current, confirm must match.
class ChangePasswordFormState {
  const ChangePasswordFormState({
    this.current = '',
    this.newPassword = '',
    this.confirm = '',
  });

  final String current;
  final String newPassword;
  final String confirm;

  static const int minLength = 8;

  String? get currentError =>
      current.isEmpty ? 'Enter your current password' : null;

  String? get newError {
    if (newPassword.length < minLength) {
      return 'Password must be at least 8 characters';
    }
    if (current.isNotEmpty && newPassword == current) {
      return 'New password must be different from your current password';
    }
    return null;
  }

  String? get confirmError {
    if (confirm.isEmpty) return 'Re-enter your new password';
    if (confirm != newPassword) return "Passwords don't match";
    return null;
  }

  bool get canSubmit =>
      currentError == null && newError == null && confirmError == null;

  ChangePasswordFormState copyWith({
    String? current,
    String? newPassword,
    String? confirm,
  }) =>
      ChangePasswordFormState(
        current: current ?? this.current,
        newPassword: newPassword ?? this.newPassword,
        confirm: confirm ?? this.confirm,
      );
}
