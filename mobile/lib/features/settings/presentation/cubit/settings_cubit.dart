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
    this.exchangeRateUpdatedAt = '2026-12-20T00:00:00Z',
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

  PublicConfig copyWith({
    String? whatsAppNumber,
    double? krwToSarRate,
    String? exchangeRateUpdatedAt,
  }) =>
      PublicConfig(
        whatsAppNumber: whatsAppNumber ?? this.whatsAppNumber,
        krwToSarRate: krwToSarRate ?? this.krwToSarRate,
        exchangeRateUpdatedAt: exchangeRateUpdatedAt ?? this.exchangeRateUpdatedAt,
      );

  @override
  List<Object?> get props => [
        companyNameAr,
        companyNameEn,
        countryCode,
        whatsAppNumber,
        defaultCurrency,
        krwToSarRate,
        exchangeRateUpdatedAt,
      ];
}

class SettingsState extends Equatable {
  final Locale locale;
  final ThemeMode themeMode;
  final String currency;
  final bool apiKeyConfigured;
  final String apiKeyMasked;
  final PublicConfig publicConfig;

  const SettingsState({
    required this.locale,
    required this.themeMode,
    required this.currency,
    this.apiKeyConfigured = false,
    this.apiKeyMasked = '',
    this.publicConfig = const PublicConfig(),
  });

  SettingsState copyWith({
    Locale? locale,
    ThemeMode? themeMode,
    String? currency,
    bool? apiKeyConfigured,
    String? apiKeyMasked,
    PublicConfig? publicConfig,
  }) =>
      SettingsState(
        locale: locale ?? this.locale,
        themeMode: themeMode ?? this.themeMode,
        currency: currency ?? this.currency,
        apiKeyConfigured: apiKeyConfigured ?? this.apiKeyConfigured,
        apiKeyMasked: apiKeyMasked ?? this.apiKeyMasked,
        publicConfig: publicConfig ?? this.publicConfig,
      );

  @override
  List<Object?> get props => [
        locale,
        themeMode,
        currency,
        apiKeyConfigured,
        apiKeyMasked,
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
            publicConfig: PublicConfig(
              whatsAppNumber: _storage.getWhatsAppNumber(),
              krwToSarRate: _storage.getKrwToSarRate(),
              exchangeRateUpdatedAt: _storage.getFxUpdatedAt(),
            ),
          ),
        );

  Future<void> loadPublicConfig() async {
    await _api.syncFxRatesIfStale();
    final hasKey = await _api.hasApiKey();
    final masked = await _api.getApiKeyMasked();
    emit(
      state.copyWith(
        apiKeyConfigured: hasKey,
        apiKeyMasked: masked,
        publicConfig: state.publicConfig.copyWith(
          whatsAppNumber: _storage.getWhatsAppNumber(),
          krwToSarRate: _storage.getKrwToSarRate(),
          exchangeRateUpdatedAt: _storage.getFxUpdatedAt(),
        ),
      ),
    );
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

  Future<void> updateWhatsAppNumber(String number) async {
    await _storage.setWhatsAppNumber(number);
    emit(
      state.copyWith(
        publicConfig: state.publicConfig.copyWith(whatsAppNumber: _storage.getWhatsAppNumber()),
      ),
    );
  }

  Future<bool> updateEncarApiKey(String key) async {
    await _api.setApiKey(key);
    final hasKey = await _api.hasApiKey();
    final masked = await _api.getApiKeyMasked();
    emit(state.copyWith(apiKeyConfigured: hasKey, apiKeyMasked: masked));
    return hasKey;
  }

  Future<bool> syncFxNow() async {
    final ok = await _api.forceSyncFxRates();
    if (ok) {
      emit(
        state.copyWith(
          publicConfig: state.publicConfig.copyWith(
            krwToSarRate: _storage.getKrwToSarRate(),
            exchangeRateUpdatedAt: _storage.getFxUpdatedAt(),
          ),
        ),
      );
    }
    return ok;
  }
}
