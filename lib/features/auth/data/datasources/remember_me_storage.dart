import 'package:shared_preferences/shared_preferences.dart';

/// "Remember me" on the sign-in screen: the email to fill in next time.
///
/// Only the email is kept here. The password is offered to the phone's
/// password manager (Google Password Manager), never stored by the app.
/// Kept apart from [AuthTokenStorage] so signing out does not forget it.
class RememberMeStorage {
  static const _key = 'remembered_email';
  final SharedPreferences prefs;
  RememberMeStorage(this.prefs);

  String? get email {
    final saved = prefs.getString(_key);
    return (saved == null || saved.isEmpty) ? null : saved;
  }

  Future<void> remember(String email) => prefs.setString(_key, email.trim());

  Future<void> forget() => prefs.remove(_key);
}
