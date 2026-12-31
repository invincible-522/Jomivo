abstract final class AppConfig {
  static const appNameBn = 'আয় ব্যয়';
  static const appNameEn = 'AAY BYAY';

  /// The "Web application" OAuth client id from Google Cloud. Google sign-in
  /// stays off without it: `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );
}
