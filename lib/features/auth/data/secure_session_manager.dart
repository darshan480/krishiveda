import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../data/models/user_role.dart';
import '../domain/auth_state.dart';

/// Contract for securely storing non-password session metadata for offline
/// continuity without duplicating plaintext secrets.
abstract interface class SessionManager {
  Future<void> saveSession(AuthSession session);
  Future<AuthSession?> readSession();
  Future<String?> lastActiveUserId();
  Future<void> clearSession();
}

/// Hardware-backed / encrypted storage implementation via
/// `flutter_secure_storage`.
///
/// Stores ONLY verified user ID, email, display name, role, verification status,
/// and UTC expiry timestamp — never plaintext passwords.
class SecureStorageSessionManager implements SessionManager {
  SecureStorageSessionManager({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _sessionKey = 'krishiveda.auth.session_v1';
  static const String _lastUserIdKey = 'krishiveda.auth.last_user_id_v1';

  final FlutterSecureStorage _storage;

  @override
  Future<void> saveSession(AuthSession session) async {
    final Map<String, Object?> payload = <String, Object?>{
      'user_id': session.user.id,
      'email': session.user.email,
      'email_verified': session.user.emailVerified,
      'full_name': session.user.fullName,
      'phone': session.user.phone,
      'primary_role': session.user.primaryRole.id,
      'verified_at_utc': session.verifiedAtUtc.toUtc().toIso8601String(),
      'expires_at_utc': session.expiresAtUtc?.toUtc().toIso8601String(),
    };
    await _storage.write(key: _sessionKey, value: jsonEncode(payload));
    await _storage.write(key: _lastUserIdKey, value: session.user.id);
  }

  @override
  Future<AuthSession?> readSession() async {
    final String? raw = await _storage.read(key: _sessionKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final Map<String, dynamic> map = jsonDecode(raw) as Map<String, dynamic>;
      final String roleId =
          (map['primary_role'] as String?) ?? UserRole.farmer.id;
      final UserRole role = UserRole.values.firstWhere(
        (UserRole r) => r.id == roleId,
        orElse: () => UserRole.farmer,
      );
      final String? expiresRaw = map['expires_at_utc'] as String?;

      return AuthSession(
        user: AuthUser(
          id: map['user_id']! as String,
          email: (map['email'] as String?) ?? '',
          emailVerified: (map['email_verified'] as bool?) ?? false,
          fullName: map['full_name'] as String?,
          phone: map['phone'] as String?,
          primaryRole: role,
        ),
        isOnlineVerified: false,
        verifiedAtUtc: DateTime.parse(map['verified_at_utc']! as String).toUtc(),
        expiresAtUtc:
            expiresRaw == null ? null : DateTime.parse(expiresRaw).toUtc(),
      );
    } catch (_) {
      await clearSession();
      return null;
    }
  }

  @override
  Future<String?> lastActiveUserId() => _storage.read(key: _lastUserIdKey);

  @override
  Future<void> clearSession() async {
    await _storage.delete(key: _sessionKey);
    await _storage.delete(key: _lastUserIdKey);
  }
}
