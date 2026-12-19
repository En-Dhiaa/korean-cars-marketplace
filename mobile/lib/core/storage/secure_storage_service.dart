import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SecureStorageService {
  static const _tokenKey = 'koreaauto_jwt_token';
  static const _langKey = 'koreaauto_lang';
  static const _themeKey = 'koreaauto_dark_mode';
  static const _onboardingKey = 'koreaauto_onboarding_done';
  static const _currencyKey = 'koreaauto_currency';
  static const _serverUrlKey = 'koreaauto_server_url';

  final FlutterSecureStorage _secure;
  final SharedPreferences _prefs;

  SecureStorageService(this._secure, this._prefs);

  Future<void> saveToken(String token) => _secure.write(key: _tokenKey, value: token);
  Future<String?> getToken() => _secure.read(key: _tokenKey);
  Future<void> deleteToken() => _secure.delete(key: _tokenKey);

  String getLanguage() => _prefs.getString(_langKey) ?? 'ar';
  Future<void> setLanguage(String lang) => _prefs.setString(_langKey, lang);

  bool isDarkMode() => _prefs.getBool(_themeKey) ?? false;
  Future<void> setDarkMode(bool dark) => _prefs.setBool(_themeKey, dark);

  bool isOnboardingDone() => _prefs.getBool(_onboardingKey) ?? false;
  Future<void> setOnboardingDone() => _prefs.setBool(_onboardingKey, true);

  String getCurrency() => _prefs.getString(_currencyKey) ?? 'USD';
  Future<void> setCurrency(String currency) => _prefs.setString(_currencyKey, currency);

  String? getServerUrl() => _prefs.getString(_serverUrlKey);
  Future<void> setServerUrl(String url) => _prefs.setString(_serverUrlKey, url.trim());
}
