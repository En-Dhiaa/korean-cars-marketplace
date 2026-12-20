import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

class SecureStorageService {
  static const _langKey = 'koryana_lang';
  static const _themeKey = 'koryana_dark_mode';
  static const _onboardingKey = 'koryana_onboarding_done';
  static const _currencyKey = 'koryana_currency';
  static const _encarApiKeyPref = 'koryana_encar_api_key';
  static const _whatsAppKey = 'koryana_whatsapp_number';
  static const _fxRateKey = 'koryana_krw_sar_rate';
  static const _fxUsdRateKey = 'koryana_krw_usd_rate';
  static const _fxEurRateKey = 'koryana_krw_eur_rate';
  static const _fxUpdatedKey = 'koryana_fx_updated_at';
  static const _favoritesKey = 'koryana_offline_favorites_v2';
  static const _compareKey = 'koryana_offline_compare_v2';
  static const _searchHistoryKey = 'koryana_search_history_v2';
  static const _savedSearchesKey = 'koryana_saved_searches_v2';
  static const _ordersKey = 'koryana_local_orders_v2';
  static const _notificationsKey = 'koryana_local_notifications_v2';
  static const _notifPrefsKey = 'koryana_notif_prefs_v2';
  static const _localProfileKey = 'koryana_local_profile_v2';
  static const _cachePrefix = 'koryana_api_cache_';
  static const _quotaStateKey = 'koryana_quota_telemetry_v2';

  final FlutterSecureStorage _secure;
  final SharedPreferences _prefs;

  SecureStorageService(this._secure, this._prefs);

  // ── UI Preferences ──────────────────────────────────────────────────────────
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

  String getWhatsAppNumber() =>
      _prefs.getString(_whatsAppKey) ?? AppConfig.defaultWhatsAppNumber;
  Future<void> setWhatsAppNumber(String phone) =>
      _prefs.setString(_whatsAppKey, phone.trim());

  // ── ENCAR API Key (Secure Storage with --dart-define fallback) ──────────────
  Future<String> getEncarApiKey() async {
    final stored = (await _secure.read(key: _encarApiKeyPref) ?? '').trim();
    if (stored.isNotEmpty) return stored;
    return AppConfig.envEncarApiKey.trim();
  }

  Future<void> setEncarApiKey(String key) async {
    final clean = key.trim();
    if (clean.isEmpty) {
      await _secure.delete(key: _encarApiKeyPref);
    } else {
      await _secure.write(key: _encarApiKeyPref, value: clean);
    }
  }

  // ── Cached Exchange Rates (KRW -> SAR / USD / EUR) ──────────────────────────
  double getKrwToSarRate() =>
      _prefs.getDouble(_fxRateKey) ?? AppConfig.defaultKrwToSarRate;
  double getKrwToUsdRate() =>
      _prefs.getDouble(_fxUsdRateKey) ?? AppConfig.defaultKrwToUsdRate;
  double getKrwToEurRate() =>
      _prefs.getDouble(_fxEurRateKey) ?? AppConfig.defaultKrwToEurRate;
  String getFxUpdatedAt() =>
      _prefs.getString(_fxUpdatedKey) ?? '2026-12-20T00:00:00Z';

  Future<void> saveFxRates({
    required double sar,
    double? usd,
    double? eur,
    required String updatedAt,
  }) async {
    await _prefs.setDouble(_fxRateKey, sar);
    if (usd != null && usd > 0) await _prefs.setDouble(_fxUsdRateKey, usd);
    if (eur != null && eur > 0) await _prefs.setDouble(_fxEurRateKey, eur);
    await _prefs.setString(_fxUpdatedKey, updatedAt);
  }

  // ── Offline Local Favorites (Persisted on Phone, Works Without Internet) ────
  List<Map<String, dynamic>> loadFavoritesJson() => _readJsonList(_favoritesKey);
  Future<void> saveFavoritesJson(List<Map<String, dynamic>> items) =>
      _writeJsonList(_favoritesKey, items);

  // ── Offline Compare List ────────────────────────────────────────────────────
  List<Map<String, dynamic>> loadCompareJson() => _readJsonList(_compareKey);
  Future<void> saveCompareJson(List<Map<String, dynamic>> items) =>
      _writeJsonList(_compareKey, items);

  // ── Search History & Saved Searches ─────────────────────────────────────────
  List<String> loadSearchHistory() =>
      _prefs.getStringList(_searchHistoryKey) ?? const [];
  Future<void> saveSearchHistory(List<String> items) =>
      _prefs.setStringList(_searchHistoryKey, items);

  List<Map<String, dynamic>> loadSavedSearchesJson() => _readJsonList(_savedSearchesKey);
  Future<void> saveSavedSearchesJson(List<Map<String, dynamic>> items) =>
      _writeJsonList(_savedSearchesKey, items);

  // ── Offline Local Import Orders ─────────────────────────────────────────────
  List<Map<String, dynamic>> loadOrdersJson() => _readJsonList(_ordersKey);
  Future<void> saveOrdersJson(List<Map<String, dynamic>> items) =>
      _writeJsonList(_ordersKey, items);

  // ── Local Smart Alert Notifications & Preferences ───────────────────────────
  List<Map<String, dynamic>> loadNotificationsJson() => _readJsonList(_notificationsKey);
  Future<void> saveNotificationsJson(List<Map<String, dynamic>> items) =>
      _writeJsonList(_notificationsKey, items);

  Map<String, dynamic>? loadNotificationPrefsJson() => _readJsonMap(_notifPrefsKey);
  Future<void> saveNotificationPrefsJson(Map<String, dynamic> map) =>
      _writeJsonMap(_notifPrefsKey, map);

  // ── Optional Local User Profile ─────────────────────────────────────────────
  Map<String, dynamic>? loadLocalProfileJson() => _readJsonMap(_localProfileKey);
  Future<void> saveLocalProfileJson(Map<String, dynamic>? map) async {
    if (map == null) {
      await _prefs.remove(_localProfileKey);
    } else {
      await _writeJsonMap(_localProfileKey, map);
    }
  }

  // ── 10-Min + Stale Offline API Response Cache ───────────────────────────────
  Map<String, dynamic>? readApiCache(String key) {
    final raw = _prefs.getString('$_cachePrefix$key');
    if (raw == null || raw.isEmpty) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return null;
    }
  }

  Future<void> writeApiCache(String key, Map<String, dynamic> envelope) async {
    await _prefs.setString('$_cachePrefix$key', jsonEncode(envelope));
  }

  Future<int> clearApiCache() async {
    final keys = _prefs.getKeys().where((k) => k.startsWith(_cachePrefix)).toList();
    for (final k in keys) {
      await _prefs.remove(k);
    }
    return keys.length;
  }

  int countApiCacheEntries() =>
      _prefs.getKeys().where((k) => k.startsWith(_cachePrefix)).length;

  // ── API Quota & Diagnostics Telemetry ───────────────────────────────────────
  Map<String, dynamic> loadQuotaTelemetry() =>
      _readJsonMap(_quotaStateKey) ?? <String, dynamic>{};

  Future<void> saveQuotaTelemetry(Map<String, dynamic> data) =>
      _writeJsonMap(_quotaStateKey, data);

  // ── Internal JSON Helpers ───────────────────────────────────────────────────
  List<Map<String, dynamic>> _readJsonList(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeJsonList(String key, List<Map<String, dynamic>> list) =>
      _prefs.setString(key, jsonEncode(list));

  Map<String, dynamic>? _readJsonMap(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeJsonMap(String key, Map<String, dynamic> map) =>
      _prefs.setString(key, jsonEncode(map));
}
