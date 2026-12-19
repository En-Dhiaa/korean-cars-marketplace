import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';

class PublicConfig extends Equatable {
  final String companyNameAr;
  final String companyNameEn;
  final String whatsAppNumber;
  final String defaultCurrency;
  final String activeProvider;
  final bool isApiKeyConfigured;
  final bool notificationsEnabled;
  final String privacyPolicyAr;
  final String privacyPolicyEn;
  final String termsAr;
  final String termsEn;

  const PublicConfig({
    this.companyNameAr = 'كوريا أوتو',
    this.companyNameEn = 'KoreaAuto',
    this.whatsAppNumber = '',
    this.defaultCurrency = 'USD',
    this.activeProvider = 'EncarApi',
    this.isApiKeyConfigured = false,
    this.notificationsEnabled = false,
    this.privacyPolicyAr = '',
    this.privacyPolicyEn = '',
    this.termsAr = '',
    this.termsEn = '',
  });

  factory PublicConfig.fromJson(Map<String, dynamic> j) => PublicConfig(
        companyNameAr: (j['companyNameAr'] ?? 'كوريا أوتو').toString(),
        companyNameEn: (j['companyNameEn'] ?? 'KoreaAuto').toString(),
        whatsAppNumber: (j['whatsAppNumber'] ?? '').toString(),
        defaultCurrency: (j['defaultCurrency'] ?? 'USD').toString(),
        activeProvider: (j['activeProvider'] ?? 'EncarApi').toString(),
        isApiKeyConfigured: j['isApiKeyConfigured'] == true,
        notificationsEnabled: j['notificationsEnabled'] == true,
        privacyPolicyAr: (j['privacyPolicyAr'] ?? '').toString(),
        privacyPolicyEn: (j['privacyPolicyEn'] ?? '').toString(),
        termsAr: (j['termsAr'] ?? '').toString(),
        termsEn: (j['termsEn'] ?? '').toString(),
      );

  @override
  List<Object?> get props => [companyNameAr, companyNameEn, whatsAppNumber, defaultCurrency, isApiKeyConfigured, activeProvider];
}

class SettingsState extends Equatable {
  final Locale locale;
  final ThemeMode themeMode;
  final String currency;
  final String serverUrl;
  final PublicConfig publicConfig;

  const SettingsState({
    required this.locale,
    required this.themeMode,
    required this.currency,
    required this.serverUrl,
    this.publicConfig = const PublicConfig(),
  });

  SettingsState copyWith({
    Locale? locale,
    ThemeMode? themeMode,
    String? currency,
    String? serverUrl,
    PublicConfig? publicConfig,
  }) =>
      SettingsState(
        locale: locale ?? this.locale,
        themeMode: themeMode ?? this.themeMode,
        currency: currency ?? this.currency,
        serverUrl: serverUrl ?? this.serverUrl,
        publicConfig: publicConfig ?? this.publicConfig,
      );

  @override
  List<Object?> get props => [locale, themeMode, currency, serverUrl, publicConfig];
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
            serverUrl: _api.baseUrl,
          ),
        );

  Future<void> loadPublicConfig() async {
    try {
      final res = await _api.dio.get('/api/config/public');
      if (res.data is Map && res.data['success'] == true && res.data['data'] is Map) {
        final cfg = PublicConfig.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
        emit(state.copyWith(publicConfig: cfg));
      }
    } catch (_) {
      // Keep defaults honestly when backend is unreachable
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

  Future<void> updateServerUrl(String url) async {
    await _api.updateBaseUrl(url);
    emit(state.copyWith(serverUrl: _api.baseUrl));
    await loadPublicConfig();
  }
}
