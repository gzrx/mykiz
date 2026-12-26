import 'package:bcrypt/bcrypt.dart';
import 'package:backend/services/auth_service.dart';
import 'package:test/test.dart';

void main() {
  // Cost factor 4 for speed (production uses 10).
  const oldPassword = 'oldpass12';
  final storedHash = BCrypt.hashpw(oldPassword, BCrypt.gensalt(logRounds: 4));

  group('AuthService.validateChangePassword', () {
    test('wrong current password → 403-mapped INVALID_CREDENTIALS', () {
      final e = AuthService.validateChangePassword(
        storedHash: storedHash,
        oldPassword: 'not-the-password',
        newPassword: 'brandnew123',
      );
      expect(e, isNotNull);
      expect(e!.code, 'INVALID_CREDENTIALS');
    });

    test('new password shorter than 8 chars → VALIDATION_ERROR', () {
      final e = AuthService.validateChangePassword(
        storedHash: storedHash,
        oldPassword: oldPassword,
        newPassword: 'short7!',
      );
      expect(e, isNotNull);
      expect(e!.code, 'VALIDATION_ERROR');
    });

    test('new password equal to old → VALIDATION_ERROR', () {
      final e = AuthService.validateChangePassword(
        storedHash: storedHash,
        oldPassword: oldPassword,
        newPassword: oldPassword,
      );
      expect(e, isNotNull);
      expect(e!.code, 'VALIDATION_ERROR');
    });

    test('correct current + valid distinct new → null (accepted)', () {
      final e = AuthService.validateChangePassword(
        storedHash: storedHash,
        oldPassword: oldPassword,
        newPassword: 'brandnew123',
      );
      expect(e, isNull);
    });
  });
}
