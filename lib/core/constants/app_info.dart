/// Public details about the app shown on the About, Help and legal screens.
///
/// Keep the contact details in sync with the pages in website/.
class AppInfo {
  AppInfo._();

  static const appName = 'MediSathi';
  static const tagline = 'Your companion for never missing a dose';

  /// Team or company that publishes the app.
  static const publisher = 'MediSathi Team';
  static const country = 'Nepal';

  static const supportEmail = 'rakshyabastola32@gmail.com';
  static const feedbackEmail = 'rakshyabastola32@gmail.com';
  static const privacyEmail = 'rakshyabastola32@gmail.com';

  /// Hosted copies of the legal pages (the Play Console asks for a public
  /// privacy policy URL). Served by Firebase Hosting from website/.
  static const privacyPolicyUrl = 'https://medisathi-2a3a7.web.app/privacy';
  static const termsUrl = 'https://medisathi-2a3a7.web.app/terms';

  /// Date the current legal texts take effect.
  static const legalLastUpdated = 'November 18, 2026';
}
