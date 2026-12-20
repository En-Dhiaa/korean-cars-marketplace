import 'package:google_sign_in/google_sign_in.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../domain/entities/user_entity.dart';

/// Optional local-only profile & Google Sign-In repository (Zero Supabase required).
/// Browsing, Favorites, Compare, Saved Searches, and Import Orders work immediately without login.
class AuthRepository {
  final SecureStorageService _storage;
  bool _googleInitialized = false;

  AuthRepository(this._storage);

  Future<UserEntity?> restoreSession() async {
    final map = _storage.loadLocalProfileJson();
    if (map == null || (map['email'] ?? '').toString().isEmpty) return null;
    return UserEntity.fromSupabase(
      profile: map,
      role: (map['role'] ?? 'customer').toString(),
    );
  }

  Future<(UserEntity?, AppFailure?)> login(String email, String password) async {
    final cleanEmail = email.trim();
    if (!cleanEmail.contains('@')) {
      return (null, const AppFailure(code: 'VALIDATION_ERROR', message: 'أدخل بريداً إلكترونياً صحيحاً'));
    }
    final user = UserEntity(
      id: 'local_${cleanEmail.toLowerCase()}',
      fullName: cleanEmail.split('@').first,
      email: cleanEmail,
      phoneNumber: '',
      authProvider: 'local',
      role: 'customer',
      preferredLanguage: _storage.getLanguage(),
    );
    await _persist(user);
    return (user, null);
  }

  Future<(UserEntity?, AppFailure?)> signInWithGoogle() async {
    try {
      if (AppConfig.googleWebClientId.trim().isEmpty) {
        return (
          null,
          const AppFailure(
            code: 'GOOGLE_CONFIG_REQUIRED',
            message: 'تسجيل الدخول بـ Google اختياري؛ المفضلة والبحث يعملان محلياً مباشرة بدون حساب.',
          ),
        );
      }

      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize(
          serverClientId: AppConfig.googleWebClientId.trim(),
        );
        _googleInitialized = true;
      }

      final account = await GoogleSignIn.instance.authenticate();
      final user = UserEntity(
        id: account.id,
        fullName: (account.displayName ?? account.email.split('@').first).trim(),
        email: account.email,
        phoneNumber: '',
        avatarUrl: account.photoUrl,
        googleSubjectId: account.id,
        authProvider: 'google',
        role: 'customer',
        preferredLanguage: _storage.getLanguage(),
      );
      await _persist(user);
      return (user, null);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return (null, null);
      }
      return (
        null,
        AppFailure(
          code: 'GOOGLE_AUTH_${e.code.name.toUpperCase()}',
          message: e.description ?? 'تعذر تسجيل الدخول عبر Google.',
        ),
      );
    } catch (e) {
      return (null, AppFailure(code: 'GOOGLE_AUTH_ERROR', message: e.toString()));
    }
  }

  Future<(UserEntity?, AppFailure?)> register({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,
    required String lang,
  }) async {
    final user = UserEntity(
      id: 'local_${email.trim().toLowerCase()}',
      fullName: fullName.trim(),
      email: email.trim(),
      phoneNumber: phoneNumber.trim(),
      authProvider: 'local',
      role: 'customer',
      preferredLanguage: lang,
    );
    await _persist(user);
    return (user, null);
  }

  Future<(String?, AppFailure?)> forgotPassword(String email) async => (
        'الحساب يُحفظ محلياً على جهازك بدون خادم خارجي. يمكنك تسجيل الدخول أو تعديل بياناتك مباشرة.',
        null,
      );

  Future<(UserEntity?, AppFailure?)> updateProfile({
    required String fullName,
    required String phoneNumber,
    required String preferredLanguage,
  }) async {
    final existing = _storage.loadLocalProfileJson() ?? {};
    existing['full_name'] = fullName.trim();
    existing['phone_number'] = phoneNumber.trim();
    existing['preferred_language'] = preferredLanguage;
    existing['id'] = existing['id'] ?? 'local_owner';
    existing['email'] = existing['email'] ?? '';
    await _storage.saveLocalProfileJson(existing);
    return (
      UserEntity.fromSupabase(profile: existing, role: (existing['role'] ?? 'customer').toString()),
      null,
    );
  }

  Future<AppFailure?> changePassword(String newPassword) async => null;

  Future<AppFailure?> deleteAccount() async {
    await _storage.saveLocalProfileJson(null);
    return null;
  }

  Future<void> logout() async {
    try {
      if (_googleInitialized) await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await _storage.saveLocalProfileJson(null);
  }

  Future<void> _persist(UserEntity u) async {
    await _storage.saveLocalProfileJson({
      'id': u.id,
      'full_name': u.fullName,
      'email': u.email,
      'phone_number': u.phoneNumber,
      'avatar_url': u.avatarUrl,
      'google_subject_id': u.googleSubjectId,
      'auth_provider': u.authProvider,
      'role': u.role,
      'preferred_language': u.preferredLanguage,
    });
  }
}
