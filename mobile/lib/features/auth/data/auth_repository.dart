import '../../../../core/error/failures.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../domain/entities/user_entity.dart';

class AuthRepository {
  final ApiClient _api;
  final SecureStorageService _storage;

  AuthRepository(this._api, this._storage);

  Future<UserEntity?> restoreSession() async {
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) return null;
    try {
      final res = await _api.dio.get('/api/auth/me');
      if (res.data is Map && res.data['success'] == true && res.data['data'] is Map) {
        return UserEntity.fromJson(Map<String, dynamic>.from(res.data['data'] as Map));
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<(UserEntity?, AppFailure?)> login(String email, String password) async {
    try {
      final res = await _api.dio.post('/api/auth/login', data: {'email': email, 'password': password});
      final data = res.data['data'] as Map;
      await _storage.saveToken(data['accessToken'].toString());
      return (UserEntity.fromJson(Map<String, dynamic>.from(data['user'] as Map)), null);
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
    try {
      final res = await _api.dio.post('/api/auth/register', data: {
        'fullName': fullName,
        'email': email,
        'phoneNumber': phoneNumber,
        'password': password,
        'preferredLanguage': lang,
      });
      final data = res.data['data'] as Map;
      await _storage.saveToken(data['accessToken'].toString());
      return (UserEntity.fromJson(Map<String, dynamic>.from(data['user'] as Map)), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<(String?, AppFailure?)> forgotPassword(String email) async {
    try {
      final res = await _api.dio.post('/api/auth/forgot-password', data: {'email': email});
      return (res.data['data']?.toString(), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<AppFailure?> resetPassword(String email, String token, String newPassword) async {
    try {
      await _api.dio.post('/api/auth/reset-password', data: {
        'email': email,
        'resetToken': token,
        'newPassword': newPassword,
      });
      return null;
    } catch (e) {
      return _api.mapError(e);
    }
  }

  Future<(UserEntity?, AppFailure?)> updateProfile({
    required String fullName,
    required String phoneNumber,
    required String preferredLanguage,
  }) async {
    try {
      final res = await _api.dio.put('/api/auth/me', data: {
        'fullName': fullName,
        'phoneNumber': phoneNumber,
        'preferredLanguage': preferredLanguage,
      });
      return (UserEntity.fromJson(Map<String, dynamic>.from(res.data['data'] as Map)), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<AppFailure?> changePassword(String currentPassword, String newPassword) async {
    try {
      await _api.dio.post('/api/auth/change-password', data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });
      return null;
    } catch (e) {
      return _api.mapError(e);
    }
  }

  Future<void> logout() => _storage.deleteToken();
}
