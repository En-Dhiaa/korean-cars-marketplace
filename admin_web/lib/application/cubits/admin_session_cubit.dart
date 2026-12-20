import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/supabase_config.dart';
import '../../data/repositories/admin_supabase_repository.dart';
import '../../domain/models/admin_models.dart';

class AdminSessionState extends Equatable {
  final bool initialized;
  final bool supabaseReady;
  final bool loading;
  final AdminUserProfile? adminUser;
  final String languageCode;
  final ThemeMode themeMode;
  final String? errorMessage;

  const AdminSessionState({
    this.initialized = false,
    this.supabaseReady = false,
    this.loading = false,
    this.adminUser,
    this.languageCode = 'ar',
    this.themeMode = ThemeMode.dark,
    this.errorMessage,
  });

  AdminSessionState copyWith({
    bool? initialized,
    bool? supabaseReady,
    bool? loading,
    AdminUserProfile? adminUser,
    bool clearUser = false,
    String? languageCode,
    ThemeMode? themeMode,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AdminSessionState(
      initialized: initialized ?? this.initialized,
      supabaseReady: supabaseReady ?? this.supabaseReady,
      loading: loading ?? this.loading,
      adminUser: clearUser ? null : (adminUser ?? this.adminUser),
      languageCode: languageCode ?? this.languageCode,
      themeMode: themeMode ?? this.themeMode,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        initialized,
        supabaseReady,
        loading,
        adminUser,
        languageCode,
        themeMode,
        errorMessage,
      ];
}

class AdminSessionCubit extends Cubit<AdminSessionState> {
  final AdminSupabaseRepository repository;

  AdminSessionCubit(this.repository) : super(const AdminSessionState());

  Future<void> bootstrap() async {
    await AdminSupabaseConfig.loadSavedConnectionOverrides();
    if (!AdminSupabaseConfig.isConfigured) {
      emit(state.copyWith(initialized: true, supabaseReady: false));
      return;
    }

    try {
      await _ensureSupabaseInitialized();
      final session = Supabase.instance.client.auth.currentSession;
      if (session != null) {
        final profile = await repository.fetchCurrentAdminProfile();
        if (profile.isStaffOrAdmin) {
          emit(
            state.copyWith(
              initialized: true,
              supabaseReady: true,
              adminUser: profile,
              clearError: true,
            ),
          );
          return;
        } else {
          await repository.signOut();
        }
      }
      emit(state.copyWith(initialized: true, supabaseReady: true, clearError: true));
    } catch (e) {
      emit(
        state.copyWith(
          initialized: true,
          supabaseReady: AdminSupabaseConfig.isConfigured,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  Future<void> connectSupabaseProject(String url, String anonKey) async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      await AdminSupabaseConfig.saveConnectionOverrides(url, anonKey);
      await _ensureSupabaseInitialized();
      emit(state.copyWith(loading: false, supabaseReady: true, clearError: true));
    } catch (e) {
      emit(state.copyWith(loading: false, errorMessage: e.toString()));
    }
  }

  Future<void> signIn(String email, String password) async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final profile = await repository.signInWithEmail(email, password);
      emit(state.copyWith(loading: false, adminUser: profile, clearError: true));
    } catch (e) {
      emit(state.copyWith(loading: false, errorMessage: e.toString()));
    }
  }

  Future<void> signInWithGoogle() async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      await repository.signInWithGoogleOAuth();
      emit(state.copyWith(loading: false));
    } catch (e) {
      emit(state.copyWith(loading: false, errorMessage: e.toString()));
    }
  }

  Future<void> signOut() async {
    await repository.signOut();
    emit(state.copyWith(clearUser: true, clearError: true));
  }

  void toggleLanguage() {
    emit(state.copyWith(languageCode: state.languageCode == 'ar' ? 'en' : 'ar'));
  }

  void toggleTheme() {
    emit(
      state.copyWith(
        themeMode: state.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
      ),
    );
  }

  static bool _supabaseInitialized = false;
  Future<void> _ensureSupabaseInitialized() async {
    if (_supabaseInitialized) return;
    await Supabase.initialize(
      url: AdminSupabaseConfig.supabaseUrl,
      publishableKey: AdminSupabaseConfig.supabaseAnonKey,
    );
    _supabaseInitialized = true;
  }
}
