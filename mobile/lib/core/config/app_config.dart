class AppConfig {
  /// Public Supabase HTTPS project URL (e.g. https://<project-ref>.supabase.co).
  /// Never points to localhost or 10.0.2.2, and NEVER embeds ENCAR API keys or service_role keys.
  static const String envSupabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  /// Public Supabase publishable / anon key (protected by PostgreSQL Row Level Security).
  static const String envSupabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  /// Public Google OAuth 2.0 Web Client ID used as serverClientId for Google ID Token verification.
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '',
  );

  static const String appVersion = '2.0.0';
  static const String packageId = 'com.koreanmarketplace.koreaauto';
  static const String defaultCountryCode = 'SA';
  static const String defaultCurrency = 'SAR';
}
