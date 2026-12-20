import 'dart:convert';
import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../error/failures.dart';
import '../storage/secure_storage_service.dart';

/// Direct HTTPS client to https://api.encar-api.com/api (Zero Supabase / Zero custom backend).
/// Features:
/// - 10-minute on-device response caching (per encar-api.com terms)
/// - Stale offline cache fallback when disconnected or rate-limited (HTTP 429)
/// - In-flight concurrent request deduplication
/// - Single retry on HTTP 503
/// - X-RateLimit-Remaining telemetry tracking
class ApiClient {
  final SecureStorageService _storage;
  final Dio _dio;
  final Map<String, Future<(Map<String, dynamic>?, bool, bool, String?, AppFailure?)>> _inFlight = {};

  ApiClient(this._storage)
      : _dio = Dio(
          BaseOptions(
            baseUrl: AppConfig.encarBaseUrl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 20),
            headers: const {'Accept': 'application/json'},
            validateStatus: (status) => status != null && status < 600,
          ),
        );

  Future<bool> hasApiKey() async => (await _storage.getEncarApiKey()).isNotEmpty;

  Future<String> getApiKeyMasked() async {
    final k = await _storage.getEncarApiKey();
    if (k.isEmpty) return 'Not configured';
    if (k.length <= 10) return '••••';
    return '${k.substring(0, 8)}••••${k.substring(k.length - 4)}';
  }

  Future<void> setApiKey(String key) => _storage.setEncarApiKey(key);

  /// Fetches JSON from ENCAR API with 10-minute caching + offline stale fallback.
  /// Returns `(data, fromCache, isStale, cachedAtIso, failure)`.
  Future<(Map<String, dynamic>?, bool, bool, String?, AppFailure?)> getCachedEncarJson(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool forceRefresh = false,
  }) async {
    final cacheKey = _buildCacheKey(path, queryParameters);
    final cached = _storage.readApiCache(cacheKey);

    if (!forceRefresh && cached != null) {
      final cachedAtStr = (cached['cachedAt'] ?? '').toString();
      final cachedAt = DateTime.tryParse(cachedAtStr);
      if (cachedAt != null &&
          DateTime.now().toUtc().difference(cachedAt) < AppConfig.apiCacheTtl &&
          cached['data'] is Map) {
        return (
          Map<String, dynamic>.from(cached['data'] as Map),
          true,
          false,
          cachedAtStr,
          null,
        );
      }
    }

    // Coalesce identical concurrent requests so we don't burn the 100/day quota.
    final active = _inFlight[cacheKey];
    if (active != null) return active;

    final future = _executeEncarRequest(path, queryParameters, cacheKey, cached);
    _inFlight[cacheKey] = future;
    try {
      return await future;
    } finally {
      _inFlight.remove(cacheKey);
    }
  }

  Future<(Map<String, dynamic>?, bool, bool, String?, AppFailure?)> _executeEncarRequest(
    String path,
    Map<String, dynamic>? queryParameters,
    String cacheKey,
    Map<String, dynamic>? staleCache,
  ) async {
    final apiKey = await _storage.getEncarApiKey();
    if (apiKey.isEmpty) {
      return (
        null,
        false,
        false,
        null,
        const AppFailure(
          code: 'API_KEY_NOT_CONFIGURED',
          message: 'مفتاح ENCAR API غير مضبوط بعد. أضفه من الحساب → إعدادات ENCAR API.',
        ),
      );
    }

    final sw = Stopwatch()..start();
    Response<dynamic>? resp;
    AppFailure? failure;

    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        resp = await _dio.get<dynamic>(
          path,
          queryParameters: queryParameters,
          options: Options(headers: {'x-api-key': apiKey}),
        );
        // Single retry on HTTP 503 per encar-api.com policy
        if (resp.statusCode == 503 && attempt == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 800));
          continue;
        }
        break;
      } on DioException catch (e) {
        failure = _mapDioError(e);
        break;
      } catch (e) {
        failure = AppFailure(code: 'NETWORK_ERROR', message: e.toString());
        break;
      }
    }
    sw.stop();

    if (resp != null) {
      final status = resp.statusCode ?? 0;
      final remaining = int.tryParse(resp.headers.value('x-ratelimit-remaining') ?? '');
      final limit = int.tryParse(resp.headers.value('x-ratelimit-limit') ?? '') ?? 100;
      final reset = resp.headers.value('x-ratelimit-reset') ?? 'midnight UTC';

      await _recordTelemetry(
        endpoint: path,
        httpStatus: status,
        latencyMs: sw.elapsedMilliseconds,
        limit: limit,
        remaining: remaining,
        reset: reset,
        error: status >= 400 ? 'HTTP $status' : null,
      );

      if (status >= 200 && status < 300 && resp.data is Map) {
        final data = Map<String, dynamic>.from(resp.data as Map);
        final nowIso = DateTime.now().toUtc().toIso8601String();
        await _storage.writeApiCache(cacheKey, {
          'cachedAt': nowIso,
          'data': data,
        });
        return (data, false, false, nowIso, null);
      }

      if (status == 404) {
        return (
          null,
          false,
          false,
          null,
          const AppFailure(
            code: 'SOLD_OR_REMOVED',
            message: 'تم بيع هذه السيارة أو إزالتها من موقع ENCAR.',
            statusCode: 404,
          ),
        );
      }

      if (status == 401) {
        return (
          null,
          false,
          false,
          null,
          const AppFailure(
            code: 'INVALID_API_KEY',
            message: 'مفتاح ENCAR API غير صالح أو انتهت صلاحيته.',
            statusCode: 401,
          ),
        );
      }

      if (status == 429) {
        failure = const AppFailure(
          code: 'RATE_LIMITED',
          message: 'تم استهلاك الحد اليومي (100 طلب/يوم). يتم عرض آخر بيانات محفوظة مؤقتاً.',
          statusCode: 429,
        );
      } else {
        failure = AppFailure(
          code: 'PROVIDER_ERROR',
          message: 'استجابة غير متوقعة من الخادم (HTTP $status).',
          statusCode: status,
        );
      }
    } else {
      await _recordTelemetry(
        endpoint: path,
        httpStatus: 0,
        latencyMs: sw.elapsedMilliseconds,
        error: failure?.message ?? 'Offline',
      );
    }

    // Serve stale offline cache cleanly when offline or rate-limited!
    if (staleCache != null && staleCache['data'] is Map) {
      return (
        Map<String, dynamic>.from(staleCache['data'] as Map),
        true,
        true,
        (staleCache['cachedAt'] ?? '').toString(),
        null,
      );
    }

    return (null, false, false, null, failure);
  }

  Future<void> syncFxRatesIfStale() async {
    final last = DateTime.tryParse(_storage.getFxUpdatedAt());
    if (last != null && DateTime.now().toUtc().difference(last).inHours < 24) return;
    await forceSyncFxRates();
  }

  Future<bool> forceSyncFxRates() async {
    try {
      final resp = await Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      ).get<dynamic>(AppConfig.fxEndpoint);
      if (resp.statusCode == 200 && resp.data is Map) {
        final rates = (resp.data as Map)['rates'];
        if (rates is Map) {
          final sar = (rates['SAR'] as num?)?.toDouble();
          final usd = (rates['USD'] as num?)?.toDouble();
          final eur = (rates['EUR'] as num?)?.toDouble();
          if (sar != null && sar > 0) {
            await _storage.saveFxRates(
              sar: sar,
              usd: usd,
              eur: eur,
              updatedAt: DateTime.now().toUtc().toIso8601String(),
            );
            return true;
          }
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> getDiagnostics() async {
    final t = _storage.loadQuotaTelemetry();
    final keyConfigured = await hasApiKey();
    final maskedKey = await getApiKeyMasked();
    return {
      'mode': 'Direct ENCAR API + Offline Phone Storage (No Supabase)',
      'encarBaseUrl': AppConfig.encarBaseUrl,
      'apiKeyConfigured': keyConfigured,
      'apiKeyMasked': maskedKey,
      'lastHttpStatus': t['lastHttpStatus'],
      'lastResponseTimeMs': t['lastResponseTimeMs'],
      'lastSuccessfulRequestAt': t['lastSuccessfulRequestAt'],
      'rateLimitLimit': t['rateLimitLimit'] ?? 100,
      'rateLimitRemaining': t['rateLimitRemaining'],
      'rateLimitReset': t['rateLimitReset'] ?? 'midnight UTC',
      'requestsToday': t['requestsToday'] ?? 0,
      'cacheEntriesCount': _storage.countApiCacheEntries(),
      'lastError': t['lastError'],
      'krwToSarRate': _storage.getKrwToSarRate(),
      'fxUpdatedAt': _storage.getFxUpdatedAt(),
    };
  }

  Future<void> _recordTelemetry({
    required String endpoint,
    required int httpStatus,
    required int latencyMs,
    int? limit,
    int? remaining,
    String? reset,
    String? error,
  }) async {
    final prev = _storage.loadQuotaTelemetry();
    final todayKey = DateTime.now().toUtc().toIso8601String().split('T').first;
    final prevDay = (prev['dayUtc'] ?? '').toString();
    final count = (prevDay == todayKey ? ((prev['requestsToday'] as int?) ?? 0) : 0) + 1;

    final next = <String, dynamic>{
      'dayUtc': todayKey,
      'requestsToday': count,
      'lastEndpoint': endpoint,
      'lastHttpStatus': httpStatus,
      'lastResponseTimeMs': latencyMs,
      'rateLimitLimit': limit ?? prev['rateLimitLimit'] ?? 100,
      'rateLimitRemaining': remaining ?? prev['rateLimitRemaining'],
      'rateLimitReset': reset ?? prev['rateLimitReset'] ?? 'midnight UTC',
      'lastError': error,
      'lastSuccessfulRequestAt': (httpStatus >= 200 && httpStatus < 300)
          ? DateTime.now().toUtc().toIso8601String()
          : prev['lastSuccessfulRequestAt'],
    };
    await _storage.saveQuotaTelemetry(next);
  }

  String _buildCacheKey(String path, Map<String, dynamic>? params) {
    final sorted = <String, String>{};
    if (params != null) {
      final keys = params.keys.toList()..sort();
      for (final k in keys) {
        final v = params[k];
        if (v != null && v.toString().trim().isNotEmpty) {
          sorted[k] = v.toString().trim();
        }
      }
    }
    return '$path|${jsonEncode(sorted)}';
  }

  AppFailure _mapDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return const AppFailure(
          code: 'NETWORK_ERROR',
          message: 'انتهت مهلة الاتصال بالخادم. تحقق من اتصال الإنترنت.',
        );
      case DioExceptionType.connectionError:
        return const AppFailure(
          code: 'NETWORK_ERROR',
          message: 'لا يوجد اتصال بالإنترنت — يمكنك تصفح المفضلة والسيارات المحفوظة محلياً.',
        );
      default:
        return AppFailure(
          code: 'NETWORK_ERROR',
          message: e.message ?? 'تعذر الاتصال بموقع encar-api.com.',
        );
    }
  }

  AppFailure mapError(Object error) {
    if (error is AppFailure) return error;
    if (error is DioException) return _mapDioError(error);
    return AppFailure(code: 'UNEXPECTED_ERROR', message: error.toString());
  }
}
