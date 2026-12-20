import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

class SecureStorageService {
  static const _langKey = 'koryana_lang';
  static const _themeKey = 'koryana_dark_mode';
  static const _onboardingKey = 'koryana_onboarding_done';
  static const _currencyKey = 'koryana_currency';
  static const _supabaseUrlKey = 'koryana_supabase_url';
  static const _supabaseAnonKey = 'koryana_supabase_anon_key';

  final FlutterSecureStorage _secure;
  final SharedPreferences _prefs;

  SecureStorageService(this._secure, this._prefs);

  String getLanguage() => _prefs.getString(_langKey) ?? 'ar';
  Future<void> setLanguage(String lang) => _prefs.setString(_langKey, lang);

  bool isDarkMode() => _prefs.getBool(_themeKey) ?? true;
  Future<void> setDarkMode(bool dark) => _prefs.setBool(_themeKey, dark);

  bool isOnboardingDone() => _prefs.getBool(_onboardingKey) ?? false;
  Future<void> setOnboardingDone() => _prefs.setBool(_onboardingKey, true);

  String getCurrency() {
    final saved = (_prefs.getString(_currencyKey) ?? AppConfig.defaultCurrency).toUpperCase();
    if (!const ['SAR', 'USD', 'EUR', 'KRW'].contains(saved)) {
      return AppConfig.defaultCurrency;
    }
    return saved;
  }

  Future<void> setCurrency(String currency) =>
      _prefs.setString(_currencyKey, currency.toUpperCase());

  String getSupabaseUrl() {
    if (AppConfig.envSupabaseUrl.trim().isNotEmpty) {
      return AppConfig.envSupabaseUrl.trim();
    }
    return (_prefs.getString(_supabaseUrlKey) ?? '').trim();
  }

  Future<void> setSupabaseUrl(String url) =>
      _prefs.setString(_supabaseUrlKey, url.trim());

  Future<String> getSupabaseAnonKey() async {
    if (AppConfig.envSupabaseAnonKey.trim().isNotEmpty) {
      return AppConfig.envSupabaseAnonKey.trim();
    }
    return (await _secure.read(key: _supabaseAnonKey) ??
            _prefs.getString(_supabaseAnonKey) ??
            '')
        .trim();
  }

  Future<void> setSupabaseAnonKey(String key) async {
    await _secure.write(key: _supabaseAnonKey, value: key.trim());
    await _prefs.setString(_supabaseAnonKey, key.trim());
  }
}
