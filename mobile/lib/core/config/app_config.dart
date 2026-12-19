class AppConfig {
  /// Base URL of the KoreaAuto ASP.NET Core backend API.
  /// No external ENCAR API keys are ever stored in the mobile app.
  static const String defaultApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5080',
  );

  static const String appVersion = '1.0.0';
  static const String packageId = 'com.koreanmarketplace.koreaauto';
}
