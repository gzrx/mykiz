import 'dart:io';

import 'package:bcrypt/bcrypt.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:postgres/postgres.dart';

import 'database.dart';

/// Result of a successful login operation.
class LoginResult {
  const LoginResult({
    required this.token,
    required this.user,
  });

  /// The signed JWT token string.
  final String token;

  /// User data to include in the response.
  final Map<String, dynamic> user;
}

/// Error thrown when authentication fails.
class AuthException implements Exception {
  const AuthException({
    required this.code,
    required this.message,
  });

  final String code;
  final String message;
}

/// Service responsible for user authentication, JWT issuance, and password
/// hashing.
class AuthService {
  /// Authenticates a user by identifier and password.
  ///
  /// Looks up the user by identifier (Matric Number or Staff ID), verifies
  /// the password against the stored bcrypt hash, and issues a JWT on success.
  ///
  /// Throws [AuthException] with code "INVALID_CREDENTIALS" if the user is
  /// not found or the password does not match. The error message is generic
  /// to avoid revealing which field is wrong.
  Future<LoginResult> login(String identifier, String password) async {
    // Query user by identifier
    final result = await Database.query(
      'SELECT id, identifier, password_hash, role, name, created_at FROM users '
      'WHERE identifier = @identifier',
      parameters: {'identifier': identifier},
    );

    if (result.isEmpty) {
      throw const AuthException(
        code: 'INVALID_CREDENTIALS',
        message: 'The provided ID or password is incorrect.',
      );
    }

    final row = result.first;
    final storedHash = row[2] as String; // password_hash

    // Verify password against stored bcrypt hash
    final isValid = BCrypt.checkpw(password, storedHash);

    if (!isValid) {
      throw const AuthException(
        code: 'INVALID_CREDENTIALS',
        message: 'The provided ID or password is incorrect.',
      );
    }

    final userId = row[0] as String; // id (UUID)
    final userIdentifier = row[1] as String; // identifier
    final role = row[3] as String; // role
    final name = row[4] as String; // name
    final createdAt = row[5] as DateTime; // created_at

    // Issue JWT with HMAC-SHA256
    final token = _signToken(userId: userId, role: role);

    return LoginResult(
      token: token,
      user: {
        'id': userId,
        'identifier': userIdentifier,
        'name': name,
        'role': role,
        'createdAt': createdAt.toIso8601String(),
      },
    );
  }

  /// Registers a new student account and issues a JWT (instant login).
  ///
  /// Role is always forced to `student`. Creates the `users` row and its
  /// matching `student_profiles` row in a single transaction. Throws
  /// [AuthException] with code `IDENTIFIER_TAKEN` if the matric number is
  /// already in use.
  Future<LoginResult> register({
    required String identifier,
    required String name,
    required String password,
    required String email,
    String? photoKey,
  }) async {
    final existing = await Database.query(
      'SELECT 1 FROM users WHERE identifier = @identifier',
      parameters: {'identifier': identifier},
    );
    if (existing.isNotEmpty) {
      throw const AuthException(
        code: 'IDENTIFIER_TAKEN',
        message: 'That matric number is already registered.',
      );
    }

    final passwordHash = hashPassword(password);

    final String userId;
    final DateTime createdAt;
    try {
      final row = await Database.transaction((tx) async {
        final userResult = await tx.execute(
          Sql.named(
            'INSERT INTO users (identifier, password_hash, role, name) '
            "VALUES (@identifier, @hash, 'student', @name) "
            'RETURNING id, created_at',
          ),
          parameters: {
            'identifier': identifier,
            'hash': passwordHash,
            'name': name,
          },
        );
        final id = userResult.first[0] as String;
        await tx.execute(
          Sql.named(
            'INSERT INTO student_profiles (user_id, email, photo_key) '
            'VALUES (@userId, @email, @photoKey)',
          ),
          parameters: {
            'userId': id,
            'email': email,
            'photoKey': photoKey,
          },
        );
        return (id, userResult.first[1] as DateTime);
      });
      userId = row.$1;
      createdAt = row.$2;
    } on ServerException catch (e) {
      // Unique-violation safety net for a concurrent duplicate registration.
      if (e.code == '23505') {
        throw const AuthException(
          code: 'IDENTIFIER_TAKEN',
          message: 'That matric number is already registered.',
        );
      }
      rethrow;
    }

    final token = _signToken(userId: userId, role: 'student');

    return LoginResult(
      token: token,
      user: {
        'id': userId,
        'identifier': identifier,
        'name': name,
        'role': 'student',
        'createdAt': createdAt.toIso8601String(),
      },
    );
  }

  /// Pure validation of a change-password request against the stored hash.
  ///
  /// Returns an [AuthException] describing the first failure, or null if the
  /// request is valid. Kept static + pure so it can be unit-tested without a
  /// live database. `INVALID_CREDENTIALS` is mapped to HTTP 403 by the route
  /// (not 401) so the client's global 401→logout handler never fires.
  static AuthException? validateChangePassword({
    required String storedHash,
    required String oldPassword,
    required String newPassword,
  }) {
    if (!BCrypt.checkpw(oldPassword, storedHash)) {
      return const AuthException(
        code: 'INVALID_CREDENTIALS',
        message: 'The current password is incorrect.',
      );
    }
    if (newPassword.length < 8) {
      return const AuthException(
        code: 'VALIDATION_ERROR',
        message: 'Password must be at least 8 characters.',
      );
    }
    if (newPassword == oldPassword) {
      return const AuthException(
        code: 'VALIDATION_ERROR',
        message: 'New password must be different from your current password.',
      );
    }
    return null;
  }

  /// Changes an authenticated user's password.
  ///
  /// Loads the stored hash, runs [validateChangePassword], and on success
  /// writes the new bcrypt hash. Throws [AuthException] on any failure.
  /// The session/token is intentionally left untouched.
  Future<void> changePassword({
    required String userId,
    required String oldPassword,
    required String newPassword,
  }) async {
    final result = await Database.query(
      'SELECT password_hash FROM users WHERE id = @id',
      parameters: {'id': userId},
    );
    if (result.isEmpty) {
      // Should not happen for a valid JWT; treat as a bad-credentials failure.
      throw const AuthException(
        code: 'INVALID_CREDENTIALS',
        message: 'The current password is incorrect.',
      );
    }
    final storedHash = result.first[0] as String;

    final error = validateChangePassword(
      storedHash: storedHash,
      oldPassword: oldPassword,
      newPassword: newPassword,
    );
    if (error != null) throw error;

    await Database.query(
      'UPDATE users SET password_hash = @hash WHERE id = @id',
      parameters: {'hash': hashPassword(newPassword), 'id': userId},
    );
  }

  /// Signs a JWT for the given user id and role (HMAC-SHA256, 24h expiry).
  String _signToken({required String userId, required String role}) {
    final jwtSecret = Platform.environment['JWT_SECRET'] ??
        'change-me-to-a-secure-random-string';
    final jwt = JWT(
      {'sub': userId, 'role': role},
      issuer: 'mykiz-backend',
    );
    return jwt.sign(
      SecretKey(jwtSecret),
      algorithm: JWTAlgorithm.HS256,
      expiresIn: const Duration(seconds: 86400),
    );
  }

  /// Hashes a password using bcrypt with a minimum cost factor of 10.
  ///
  /// Used for creating new user accounts or updating passwords.
  String hashPassword(String password) {
    final salt = BCrypt.gensalt(logRounds: 10);
    return BCrypt.hashpw(password, salt);
  }
}
