import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "Remember me" on the sign-in screen: the email and password to fill in
/// next time.
///
/// The email is kept in shared preferences. The password goes to
/// [FlutterSecureStorage], which encrypts it with a key held by Android's
/// Keystore, so other apps cannot read it.
/// Kept apart from [AuthTokenStorage] so signing out does not forget it.
class RememberMeStorage {
  static const _emailKey = 'remembered_email';
  static const _passwordKey = 'remembered_password';

  final SharedPreferences prefs;
  final FlutterSecureStorage secure;
  RememberMeStorage(this.prefs, {this.secure = const FlutterSecureStorage()});

  String? get email {
    final saved = prefs.getString(_emailKey);
    return (saved == null || saved.isEmpty) ? null : saved;
  }

  /// The saved password, or null. Null too if the phone's keystore cannot
  /// open it any more (for example after a backup was restored elsewhere).
  Future<String?> readPassword() async {
    try {
      final saved = await secure.read(key: _passwordKey);
      return (saved == null || saved.isEmpty) ? null : saved;
    } catch (_) {
      await _deletePassword();
      return null;
    }
  }

  Future<void> remember(String email, String password) async {
    await prefs.setString(_emailKey, email.trim());
    try {
      await secure.write(key: _passwordKey, value: password);
    } catch (_) {
      // Without a working keystore only the email is remembered.
    }
  }

  /// After a password change on this phone: keeps a remembered login current.
  Future<void> updatePassword(String forEmail, String password) async {
    if (email?.toLowerCase() != forEmail.trim().toLowerCase()) return;
    if (await readPassword() == null) return;
    try {
      await secure.write(key: _passwordKey, value: password);
    } catch (_) {}
  }

  Future<void> forget() async {
    await prefs.remove(_emailKey);
    await _deletePassword();
  }

  Future<void> _deletePassword() async {
    try {
      await secure.delete(key: _passwordKey);
    } catch (_) {}
  }
}
