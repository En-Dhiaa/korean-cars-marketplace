import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';

class PublicConfig extends Equatable {
  final String companyNameAr;
  final String companyNameEn;
  final String countryCode;
  final String countryNameAr;
  final String countryNameEn;
  final String whatsAppNumber;
  final String defaultCurrency;
  final double krwToSarRate;
  final String exchangeRateUpdatedAt;
  final String exchangeRateSource;
  final double shippingSedanSar;
  final double shippingSuvSar;
  final double customsDutyPercent;
  final double vatPercent;
  final double clearanceFeeSar;
  final double additionalFeesSar;
  final bool serviceMarginEnabled;
  final double serviceFeeFixedSar;
  final bool notificationsEnabled;
  final String privacyPolicyAr;
  final String privacyPolicyEn;
  final String termsAr;
  final String termsEn;

  const PublicConfig({
    this.companyNameAr = 'كوريانا',
    this.companyNameEn = 'Koryana',
    this.countryCode = 'SA',
    this.countryNameAr = 'المملكة العربية السعودية',
    this.countryNameEn = 'Kingdom of Saudi Arabia',
    this.whatsAppNumber = '966500000000',
    this.defaultCurrency = 'SAR',
    this.krwToSarRate = 0.00279,
    this.exchangeRateUpdatedAt = '2026-12-19T12:00:00Z',
    this.exchangeRateSource = 'open.er-api.com (Mid-market KRW/SAR)',
    this.shippingSedanSar = 4500,
    this.shippingSuvSar = 5200,
    this.customsDutyPercent = 5.0,
    this.vatPercent = 15.0,
    this.clearanceFeeSar = 1800,
    this.additionalFeesSar = 1200,
    this.serviceMarginEnabled = true,
    this.serviceFeeFixedSar = 1500,
    this.notificationsEnabled = true,
    this.privacyPolicyAr = '',
    this.privacyPolicyEn = '',
    this.termsAr = '',
    this.termsEn = '',
  });

  factory PublicConfig.fromSettingsMap(Map<String, String> m) {
    double d(String k, double def) => double.tryParse(m[k] ?? '') ?? def;
    return PublicConfig(
      companyNameAr: m['company_name_ar'] ?? 'كوريانا',
      companyNameEn: m['company_name_en'] ?? 'Koryana',
      countryCode: m['target_country_code'] ?? 'SA',
      countryNameAr: m['target_country_name_ar'] ?? 'المملكة العربية السعودية',
      countryNameEn: m['target_country_name_en'] ?? 'Kingdom of Saudi Arabia',
      whatsAppNumber: m['whatsapp_number'] ?? '966500000000',
      defaultCurrency: m['default_currency'] ?? 'SAR',
      krwToSarRate: d('krw_to_sar_rate', 0.00279),
      exchangeRateUpdatedAt: m['exchange_rate_updated_at'] ?? '2026-12-19T12:00:00Z',
      exchangeRateSource: m['exchange_rate_source'] ?? 'open.er-api.com (Mid-market KRW/SAR)',
      shippingSedanSar: d('import_shipping_sedan_sar', 4500),
      shippingSuvSar: d('import_shipping_suv_sar', 5200),
      customsDutyPercent: d('import_customs_duty_percent', 5.0),
      vatPercent: d('import_vat_percent', 15.0),
      clearanceFeeSar: d('import_clearance_fee_sar', 1800),
      additionalFeesSar: d('import_additional_fees_sar', 1200),
      serviceMarginEnabled: (m['import_service_margin_enabled'] ?? 'true') == 'true',
      serviceFeeFixedSar: d('import_service_fee_fixed_sar', 1500),
      notificationsEnabled: (m['notifications_enabled'] ?? 'true') == 'true',
      privacyPolicyAr: m['privacy_policy_ar'] ?? '',
      privacyPolicyEn: m['privacy_policy_en'] ?? '',
      termsAr: m['terms_ar'] ?? '',
      termsEn: m['terms_en'] ?? '',
    );
  }

  @override
  List<Object?> get props => [
        companyNameAr,
        companyNameEn,
        countryCode,
        whatsAppNumber,
        defaultCurrency,
        krwToSarRate,
        exchangeRateUpdatedAt,
        shippingSedanSar,
        shippingSuvSar,
        customsDutyPercent,
        vatPercent,
        serviceMarginEnabled,
        serviceFeeFixedSar,
      ];
}

class SettingsState extends Equatable {
  final Locale locale;
  final ThemeMode themeMode;
  final String currency;
  final String supabaseUrl;
  final bool supabaseConnected;
  final PublicConfig publicConfig;

  const SettingsState({
    required this.locale,
    required this.themeMode,
    required this.currency,
    required this.supabaseUrl,
    this.supabaseConnected = false,
    this.publicConfig = const PublicConfig(),
  });

  SettingsState copyWith({
    Locale? locale,
    ThemeMode? themeMode,
    String? currency,
    String? supabaseUrl,
    bool? supabaseConnected,
    PublicConfig? publicConfig,
  }) =>
      SettingsState(
        locale: locale ?? this.locale,
        themeMode: themeMode ?? this.themeMode,
        currency: currency ?? this.currency,
        supabaseUrl: supabaseUrl ?? this.supabaseUrl,
        supabaseConnected: supabaseConnected ?? this.supabaseConnected,
        publicConfig: publicConfig ?? this.publicConfig,
      );

  @override
  List<Object?> get props => [
        locale,
        themeMode,
        currency,
        supabaseUrl,
        supabaseConnected,
        publicConfig,
      ];
}

class SettingsCubit extends Cubit<SettingsState> {
  final SecureStorageService _storage;
  final ApiClient _api;

  SettingsCubit(this._storage, this._api)
      : super(
          SettingsState(
            locale: Locale(_storage.getLanguage()),
            themeMode: _storage.isDarkMode() ? ThemeMode.dark : ThemeMode.light,
            currency: _storage.getCurrency(),
            supabaseUrl: _api.supabaseUrl,
            supabaseConnected: _api.isInitialized,
          ),
        );

  Future<void> loadPublicConfig() async {
    final ready = await _api.initializeIfConfigured();
    if (!ready) {
      emit(state.copyWith(supabaseConnected: false, supabaseUrl: _api.supabaseUrl));
      return;
    }
    try {
      final rows = await _api.client.from('app_settings').select('key, value');
      final map = <String, String>{
        for (final r in rows) r['key'].toString(): (r['value'] ?? '').toString(),
      };
      emit(
        state.copyWith(
          supabaseConnected: true,
          supabaseUrl: _api.supabaseUrl,
          publicConfig: PublicConfig.fromSettingsMap(map),
        ),
      );
    } catch (_) {
      emit(state.copyWith(supabaseConnected: _api.isInitialized, supabaseUrl: _api.supabaseUrl));
    }
  }

  Future<void> setLanguage(String lang) async {
    await _storage.setLanguage(lang);
    emit(state.copyWith(locale: Locale(lang)));
  }

  Future<void> toggleTheme(bool dark) async {
    await _storage.setDarkMode(dark);
    emit(state.copyWith(themeMode: dark ? ThemeMode.dark : ThemeMode.light));
  }

  Future<void> setCurrency(String currency) async {
    await _storage.setCurrency(currency);
    emit(state.copyWith(currency: currency));
  }

  Future<bool> updateSupabaseConnection(String url, String publishableKey) async {
    final ok = await _api.updateConnection(url, publishableKey);
    emit(state.copyWith(supabaseUrl: _api.supabaseUrl, supabaseConnected: ok));
    if (ok) {
      await loadPublicConfig();
    }
    return ok;
  }
}
