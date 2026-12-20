class AppConfig {
  /// Direct ENCAR API base URL (no Supabase or custom backend required).
  static const String encarBaseUrl = 'https://api.encar-api.com/api';

  /// Public ENCAR image CDN host.
  static const String encarImageHost = 'https://ci.encar.com';

  /// Build-time injected ENCAR API key via `--dart-define=ENCAR_API_KEY=...`.
  /// Never committed in plaintext to GitHub source code.
  /// Users can also update/replace this key in Profile -> API Key Settings.
  static const String envEncarApiKey = String.fromEnvironment(
    'ENCAR_API_KEY',
    defaultValue: '',
  );

  /// Live mid-market FX endpoint (cached locally for 24h; graceful fallback to 0.00279).
  static const String fxEndpoint = 'https://open.er-api.com/v6/latest/KRW';
  static const double defaultKrwToSarRate = 0.00279;
  static const double defaultKrwToUsdRate = 0.000744;
  static const double defaultKrwToEurRate = 0.000695;

  /// Optional Google OAuth Web Client ID for optional local profile sign-in.
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '',
  );

  static const String defaultWhatsAppNumber = '966500000000';
  static const String appVersion = '2.1.0';
  static const String packageId = 'com.koreanmarketplace.koreaauto';
  static const String defaultCountryCode = 'SA';
  static const String defaultCurrency = 'SAR';

  /// Keep identical responses cached locally for 10 minutes per encar-api.com policy
  /// to stay well inside the 100 requests/day free quota.
  static const Duration apiCacheTtl = Duration(minutes: 10);
}
