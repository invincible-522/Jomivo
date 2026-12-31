abstract final class AppConfig {
  static const appName = 'Jomivo';

  /// The "Web application" OAuth client id from Google Cloud. It is public, not
  /// a secret: Google also checks the package name and signing key.
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '39827477631-68i9ssqhq4v8tovf335bphd4j7kjcd9f.apps.googleusercontent.com',
  );
}
