/// Public, client-side configuration for the CryptoBazaar Android app.
///
/// Every value here is public by design (the same values ship in the web
/// app's JavaScript bundle). Server secrets stay on Vercel; the app only
/// talks to the deployed API. Override any value at build time with
/// `--dart-define=KEY=value`.
class AppConfig {
  /// Deployed Next.js monorepo on Vercel.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://cryptobazaar.co.in',
  );

  /// Clerk production publishable key (NEXT_PUBLIC_CLERK_PUBLISHABLE_KEY).
  static const clerkPublishableKey = String.fromEnvironment(
    'CLERK_PUBLISHABLE_KEY',
    defaultValue: 'pk_live_Y2xlcmsuY3J5cHRvYmF6YWFyLmNvLmluJA',
  );

  /// thirdweb client id (NEXT_PUBLIC_THIRDWEB_CLIENT_ID), reserved for the
  /// on-chain escrow work.
  static const thirdwebClientId = String.fromEnvironment(
    'THIRDWEB_CLIENT_ID',
    defaultValue: 'b96a910c9102a1c2aac31dba2e203e4b',
  );

  /// Deep link Clerk redirects to after Google sign-in in the system browser.
  /// Must be allowlisted in Clerk Dashboard → Native applications.
  static const oauthRedirectScheme = 'in.cryptobazaar.app';
  static const oauthRedirectUri = '$oauthRedirectScheme://sso-callback';

  /// Must match `version:` in pubspec.yaml (a test enforces this). Used by
  /// the in-app update check.
  static const appVersion = '0.2.0';

  /// GitHub repo whose `mobile-v*` releases carry the APKs.
  static const githubRepo = 'AgrimTawani/cryptobazaar';

  static Uri webUrl(String path) => Uri.parse('$apiBaseUrl$path');
}
