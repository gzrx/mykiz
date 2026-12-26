import 'package:admin_web/features/auth/application/change_password_form_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ChangePasswordFormState', () {
    test('empty state cannot submit', () {
      expect(const ChangePasswordFormState().canSubmit, isFalse);
    });

    test('new password under 8 chars is rejected', () {
      const s = ChangePasswordFormState(
          current: 'oldpass12', newPassword: 'short7', confirm: 'short7');
      expect(s.newError, isNotNull);
      expect(s.canSubmit, isFalse);
    });

    test('mismatched confirm is rejected', () {
      const s = ChangePasswordFormState(
          current: 'oldpass12', newPassword: 'brandnew123', confirm: 'brandnew124');
      expect(s.confirmError, isNotNull);
      expect(s.canSubmit, isFalse);
    });

    test('new equal to current is rejected', () {
      const s = ChangePasswordFormState(
          current: 'oldpass12', newPassword: 'oldpass12', confirm: 'oldpass12');
      expect(s.newError, isNotNull);
      expect(s.canSubmit, isFalse);
    });

    test('valid distinct new + matching confirm can submit', () {
      const s = ChangePasswordFormState(
          current: 'oldpass12', newPassword: 'brandnew123', confirm: 'brandnew123');
      expect(s.canSubmit, isTrue);
    });
  });
}
