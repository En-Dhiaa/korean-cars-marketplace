import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/services/fcm_push_service.dart';
import '../domain/entities/user_entity.dart';

class AuthRepository {
  final ApiClient _api;
  final FcmPushService _fcm;
  bool _googleInitialized = false;

  AuthRepository(this._api, this._fcm);

  Future<UserEntity?> restoreSession() async {
    if (!_api.isInitialized) return null;
    try {
      final session = _api.client.auth.currentSession;
      if (session == null) return null;
      final u = await _loadCurrentUserEntity();
      if (u != null) {
        await _fcm.syncDeviceTokenWithSupabase();
      }
      return u;
    } catch (_) {
      return null;
    }
  }

  Future<(UserEntity?, AppFailure?)> login(String email, String password) async {
    if (!_api.isInitialized) {
      return (
        null,
        const AppFailure(
          code: 'SUPABASE_NOT_CONFIGURED',
          message: 'Supabase cloud connection is not configured yet.',
        ),
      );
    }
    try {
      await _api.client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      await _touchLastLogin();
      await _fcm.syncDeviceTokenWithSupabase();
      return (await _loadCurrentUserEntity(), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  /// Native Google Identity Sign-In exchanging a verified Google ID Token with Supabase Auth.
  /// Requests ZERO unnecessary scopes (no Gmail, no Drive, no Contacts).
  /// Returns `(null, null)` cleanly when the user cancels the account picker dialog.
  Future<(UserEntity?, AppFailure?)> signInWithGoogle() async {
    if (!_api.isInitialized) {
      return (
        null,
        const AppFailure(
          code: 'SUPABASE_NOT_CONFIGURED',
          message: 'Supabase cloud connection is not configured yet.',
        ),
      );
    }

    try {
      if (kIsWeb || AppConfig.googleWebClientId.trim().isEmpty) {
        await _api.client.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: kIsWeb ? null : 'com.koreanmarketplace.koreaauto://login-callback/',
        );
        return (await _loadCurrentUserEntity(), null);
      }

      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize(
          serverClientId: AppConfig.googleWebClientId.trim(),
        );
        _googleInitialized = true;
      }

      final GoogleSignInAccount account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        return (
          null,
          const AppFailure(
            code: 'GOOGLE_TOKEN_MISSING',
            message: 'Google Sign-In did not return an ID token. Verify Web Client ID & SHA-1.',
          ),
        );
      }

      await _api.client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );

      await _touchLastLogin(
        avatarUrl: account.photoUrl,
        displayName: account.displayName,
        googleSub: account.id,
      );
      await _fcm.syncDeviceTokenWithSupabase();
      return (await _loadCurrentUserEntity(), null);
    } on GoogleSignInException catch (e) {
      // Do NOT show a misleading error when the user simply dismisses the account picker
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return (null, null);
      }
      return (
        null,
        AppFailure(
          code: 'GOOGLE_AUTH_${e.code.name.toUpperCase()}',
          message: e.description ?? 'Google Sign-In failed (${e.code.name}).',
        ),
      );
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<(UserEntity?, AppFailure?)> register({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,
    required String lang,
  }) async {
    if (!_api.isInitialized) {
      return (
        null,
        const AppFailure(
          code: 'SUPABASE_NOT_CONFIGURED',
          message: 'Supabase cloud connection is not configured yet.',
        ),
      );
    }
    try {
      final res = await _api.client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': fullName.trim(),
          'phone_number': phoneNumber.trim(),
          'preferred_language': lang,
        },
      );
      if (res.session == null) {
        return (
          null,
          const AppFailure(
            code: 'EMAIL_CONFIRMATION_REQUIRED',
            message: 'Account created. Please check your email inbox to confirm your address.',
          ),
        );
      }
      await _fcm.syncDeviceTokenWithSupabase();
      return (await _loadCurrentUserEntity(), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<(String?, AppFailure?)> forgotPassword(String email) async {
    if (!_api.isInitialized) {
      return (null, const AppFailure(code: 'SUPABASE_NOT_CONFIGURED', message: 'Supabase not configured'));
    }
    try {
      await _api.client.auth.resetPasswordForEmail(email.trim());
      return ('Password reset link sent to your email address.', null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<(UserEntity?, AppFailure?)> updateProfile({
    required String fullName,
    required String phoneNumber,
    required String preferredLanguage,
  }) async {
    try {
      final uid = _api.client.auth.currentUser?.id;
      if (uid == null) {
        return (null, const AppFailure(code: 'UNAUTHORIZED', message: 'Sign in required'));
      }
      await _api.client.from('profiles').update({
        'full_name': fullName.trim(),
        'phone_number': phoneNumber.trim(),
        'preferred_language': preferredLanguage,
      }).eq('id', uid);
      return (await _loadCurrentUserEntity(), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<AppFailure?> changePassword(String newPassword) async {
    try {
      await _api.client.auth.updateUser(UserAttributes(password: newPassword));
      return null;
    } catch (e) {
      return _api.mapError(e);
    }
  }

  Future<AppFailure?> deleteAccount() async {
    try {
      await _fcm.removeDeviceTokenOnLogout();
      final res = await _api.client.functions.invoke('delete-account');
      final payload = res.data is Map ? Map<String, dynamic>.from(res.data as Map) : const {};
      if (payload['success'] != true) {
        return AppFailure(
          code: 'DELETE_ACCOUNT_FAILED',
          message: (payload['message'] ?? 'Could not delete account').toString(),
        );
      }
      await logout();
      return null;
    } catch (e) {
      return _api.mapError(e);
    }
  }

  Future<void> logout() async {
    try {
      await _fcm.removeDeviceTokenOnLogout();
    } catch (_) {}
    try {
      if (_googleInitialized) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {}
    if (_api.isInitialized) {
      try {
        await _api.client.auth.signOut();
      } catch (_) {}
    }
  }

  Future<void> _touchLastLogin({
    String? avatarUrl,
    String? displayName,
    String? googleSub,
  }) async {
    final uid = _api.client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      await _api.client.from('profiles').update({
        'last_login_at': DateTime.now().toUtc().toIso8601String(),
        'avatar_url': ?avatarUrl,
        if (displayName != null && displayName.trim().isNotEmpty) 'full_name': displayName.trim(),
        'google_subject_id': ?googleSub,
      }).eq('id', uid);
    } catch (_) {}
  }

  Future<UserEntity?> _loadCurrentUserEntity() async {
    final user = _api.client.auth.currentUser;
    if (user == null) return null;

    final profile = await _api.client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    final roleRow = await _api.client
        .from('user_roles')
        .select('role')
        .eq('user_id', user.id)
        .maybeSingle();

    final role = (roleRow?['role'] ?? 'customer').toString();
    if (profile == null) {
      return UserEntity(
        id: user.id,
        fullName: (user.userMetadata?['full_name'] ??
                user.userMetadata?['name'] ??
                user.email?.split('@').first ??
                '')
            .toString(),
        email: user.email ?? '',
        phoneNumber: '',
        avatarUrl: (user.userMetadata?['avatar_url'] ?? user.userMetadata?['picture'])?.toString(),
        authProvider: (user.appMetadata['provider'] ?? 'email').toString(),
        role: role,
        preferredLanguage: 'ar',
      );
    }
    return UserEntity.fromSupabase(profile: profile, role: role);
  }
}
