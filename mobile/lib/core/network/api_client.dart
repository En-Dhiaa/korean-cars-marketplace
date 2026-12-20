import 'package:supabase_flutter/supabase_flutter.dart';
import '../error/failures.dart';
import '../storage/secure_storage_service.dart';

class ApiClient {
  final SecureStorageService _storage;
  bool _initialized = false;

  ApiClient(this._storage);

  bool get isInitialized => _initialized;

  String get supabaseUrl => _storage.getSupabaseUrl();

  SupabaseClient get client {
    if (!_initialized) {
      throw const AppFailure(
        code: 'SUPABASE_NOT_CONFIGURED',
        message: 'Supabase cloud connection is not configured yet.',
      );
    }
    return Supabase.instance.client;
  }

  Future<bool> initializeIfConfigured() async {
    if (_initialized) return true;
    final url = _storage.getSupabaseUrl();
    final key = await _storage.getSupabaseAnonKey();
    if (!url.startsWith('https://') || key.length < 20) {
      return false;
    }
    try {
      await Supabase.initialize(
        url: url,
        publishableKey: key,
      );
      _initialized = true;
      return true;
    } catch (_) {
      // Already initialized or invalid parameters
      try {
        // Test if instance is already live
        Supabase.instance.client;
        _initialized = true;
        return true;
      } catch (_) {
        return false;
      }
    }
  }

  Future<bool> updateConnection(String url, String publishableKey) async {
    await _storage.setSupabaseUrl(url);
    await _storage.setSupabaseAnonKey(publishableKey);
    return initializeIfConfigured();
  }

  AppFailure mapError(Object error) {
    if (error is AppFailure) return error;
    if (error is AuthException) {
      return AppFailure(
        code: error.code ?? 'AUTH_ERROR',
        message: error.message,
        statusCode: int.tryParse(error.statusCode ?? ''),
      );
    }
    if (error is FunctionException) {
      final details = error.details;
      if (details is Map) {
        final code = (details['errorCode'] ?? 'FUNCTION_ERROR').toString();
        final msg = (details['message'] ?? error.reasonPhrase ?? 'Edge Function error').toString();
        return AppFailure(code: code, message: msg, statusCode: error.status);
      }
      if (error.status == 404) {
        return const AppFailure(
          code: 'SOLD_OR_REMOVED',
          message: 'This vehicle has been sold or removed from ENCAR.',
          statusCode: 404,
        );
      }
      if (error.status == 429) {
        return const AppFailure(
          code: 'RATE_LIMITED',
          message: 'Daily ENCAR API quota (100/day) reached. Try again after midnight UTC.',
          statusCode: 429,
        );
      }
      return AppFailure(
        code: 'FUNCTION_ERROR',
        message: error.reasonPhrase ?? error.toString(),
        statusCode: error.status,
      );
    }
    if (error is PostgrestException) {
      return AppFailure(
        code: error.code ?? 'DB_ERROR',
        message: error.message,
      );
    }
    final text = error.toString();
    if (text.contains('SocketException') || text.contains('Failed host lookup')) {
      return const AppFailure(
        code: 'NETWORK_ERROR',
        message: 'Unable to reach Supabase cloud. Check your internet connection.',
      );
    }
    return AppFailure(code: 'UNEXPECTED_ERROR', message: text);
  }
}
