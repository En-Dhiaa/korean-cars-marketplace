import '../../../../core/error/failures.dart';
import '../../../../core/network/api_client.dart';
import '../domain/entities/car_entity.dart';

class CarsPageResult {
  final int total;
  final int page;
  final List<CarSummary> results;
  final bool fromCache;
  final bool isStale;
  final String? lastUpdatedAt;
  final String? notice;

  const CarsPageResult({
    required this.total,
    required this.page,
    required this.results,
    this.fromCache = false,
    this.isStale = false,
    this.lastUpdatedAt,
    this.notice,
  });
}

class SavedSearchItem {
  final String id;
  final String title;
  final String? manufacturer;
  final String? model;
  final int? yearFrom;
  final int? yearTo;
  final double? minPriceSar;
  final double? maxPriceSar;
  final bool notifyPush;
  final String createdAt;

  const SavedSearchItem({
    required this.id,
    required this.title,
    this.manufacturer,
    this.model,
    this.yearFrom,
    this.yearTo,
    this.minPriceSar,
    this.maxPriceSar,
    required this.notifyPush,
    required this.createdAt,
  });

  factory SavedSearchItem.fromMap(Map<String, dynamic> m) => SavedSearchItem(
        id: (m['id'] ?? '').toString(),
        title: (m['title'] ?? '').toString(),
        manufacturer: m['manufacturer']?.toString(),
        model: m['model']?.toString(),
        yearFrom: (m['year_from'] as num?)?.toInt(),
        yearTo: (m['year_to'] as num?)?.toInt(),
        minPriceSar: (m['min_price_sar'] as num?)?.toDouble(),
        maxPriceSar: (m['max_price_sar'] as num?)?.toDouble(),
        notifyPush: m['notify_push'] != false,
        createdAt: (m['created_at'] ?? '').toString(),
      );
}

class CarsRepository {
  final ApiClient _api;
  CarsRepository(this._api);

  Future<(HomeFeed?, AppFailure?)> getHomeFeed(String lang) async {
    if (!_api.isInitialized) {
      return (
        null,
        const AppFailure(
          code: 'API_KEY_NOT_CONFIGURED',
          message: 'Supabase cloud project is not connected yet.',
        ),
      );
    }
    try {
      final res = await _api.client.functions.invoke(
        'encar-catalog',
        body: {'action': 'home', 'lang': lang},
      );
      final root = Map<String, dynamic>.from(res.data as Map);
      if (root['success'] != true) {
        return (
          null,
          AppFailure(
            code: (root['errorCode'] ?? 'PROVIDER_ERROR').toString(),
            message: (root['message'] ?? 'Failed loading feed').toString(),
          ),
        );
      }
      return (HomeFeed.fromJson(Map<String, dynamic>.from(root['data'] as Map)), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<(CarsPageResult?, AppFailure?)> searchCars(
    CarFilter filter, {
    int page = 0,
    int count = 24,
    String lang = 'ar',
  }) async {
    if (!_api.isInitialized) {
      return (
        null,
        const AppFailure(
          code: 'API_KEY_NOT_CONFIGURED',
          message: 'Supabase cloud project is not connected yet.',
        ),
      );
    }
    try {
      final res = await _api.client.functions.invoke(
        'encar-catalog',
        body: filter.toQueryParams(page: page, count: count, lang: lang),
      );
      final root = Map<String, dynamic>.from(res.data as Map);
      if (root['success'] != true) {
        return (
          null,
          AppFailure(
            code: (root['errorCode'] ?? 'PROVIDER_ERROR').toString(),
            message: (root['message'] ?? 'Search failed').toString(),
          ),
        );
      }
      final d = Map<String, dynamic>.from(root['data'] as Map);
      final list = (d['results'] as List? ?? const [])
          .map((e) => CarSummary.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      return (
        CarsPageResult(
          total: (d['total'] as num?)?.toInt() ?? list.length,
          page: (d['page'] as num?)?.toInt() ?? page,
          results: list,
          fromCache: d['fromCache'] == true,
          isStale: d['isStale'] == true,
          lastUpdatedAt: d['lastUpdatedAt']?.toString(),
          notice: d['notice']?.toString(),
        ),
        null,
      );
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<(CarDetail?, AppFailure?)> getCarDetails(String id, {String lang = 'ar'}) async {
    if (!_api.isInitialized) {
      return (
        null,
        const AppFailure(
          code: 'API_KEY_NOT_CONFIGURED',
          message: 'Supabase cloud project is not connected yet.',
        ),
      );
    }
    try {
      final res = await _api.client.functions.invoke(
        'encar-catalog',
        body: {'action': 'detail', 'id': id, 'lang': lang},
      );
      final root = Map<String, dynamic>.from(res.data as Map);
      if (root['success'] != true) {
        return (
          null,
          AppFailure(
            code: (root['errorCode'] ?? 'PROVIDER_ERROR').toString(),
            message: (root['message'] ?? 'Vehicle unavailable').toString(),
          ),
        );
      }
      return (CarDetail.fromJson(Map<String, dynamic>.from(root['data'] as Map)), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<List<ShowroomCarItem>> getLocalShowroomCars() async {
    if (!_api.isInitialized) return const [];
    try {
      final rows = await _api.client
          .from('showroom_cars')
          .select()
          .neq('availability', 'sold')
          .order('is_featured', ascending: false)
          .order('created_at', ascending: false);
      return rows
          .map<ShowroomCarItem>((r) => ShowroomCarItem.fromJson(Map<String, dynamic>.from(r)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<String>> getSearchHistory() async {
    if (!_api.isInitialized || _api.client.auth.currentUser == null) return const [];
    try {
      final rows = await _api.client
          .from('search_history')
          .select('query_text')
          .order('created_at', ascending: false)
          .limit(15);
      return rows
          .map((e) => (e['query_text'] ?? '').toString())
          .where((q) => q.trim().isNotEmpty)
          .toSet()
          .take(10)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> clearSearchHistory() async {
    final uid = _api.isInitialized ? _api.client.auth.currentUser?.id : null;
    if (uid == null) return;
    try {
      await _api.client.from('search_history').delete().eq('user_id', uid);
    } catch (_) {}
  }

  Future<List<SavedSearchItem>> getSavedSearches() async {
    final uid = _api.isInitialized ? _api.client.auth.currentUser?.id : null;
    if (uid == null) return const [];
    try {
      final rows = await _api.client
          .from('saved_searches')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: false);
      return rows.map<SavedSearchItem>((r) => SavedSearchItem.fromMap(r)).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<AppFailure?> createSavedSearch({
    required String title,
    required CarFilter filter,
    bool notifyPush = true,
  }) async {
    final uid = _api.isInitialized ? _api.client.auth.currentUser?.id : null;
    if (uid == null) {
      return const AppFailure(code: 'UNAUTHORIZED', message: 'Sign in required');
    }
    try {
      await _api.client.from('saved_searches').insert({
        'user_id': uid,
        'title': title.trim(),
        'manufacturer': filter.manufacturer,
        'model': filter.model,
        'year_from': filter.yearFrom,
        'year_to': filter.yearTo,
        'min_price_sar': filter.priceFromSar,
        'max_price_sar': filter.priceToSar,
        'max_mileage_km': filter.mileageTo,
        'fuel_type': filter.fuel,
        'transmission': filter.transmission,
        'exterior_color': filter.color,
        'interior_color': filter.interiorColor,
        'notify_push': notifyPush,
      });
      return null;
    } catch (e) {
      return _api.mapError(e);
    }
  }

  Future<void> deleteSavedSearch(String id) async {
    if (!_api.isInitialized) return;
    try {
      await _api.client.from('saved_searches').delete().eq('id', id);
    } catch (_) {}
  }

  Future<(Map<String, dynamic>?, AppFailure?)> getAdminDiagnostics() async {
    if (!_api.isInitialized) {
      return (null, const AppFailure(code: 'SUPABASE_NOT_CONFIGURED', message: 'Supabase not connected'));
    }
    try {
      final res = await _api.client.functions.invoke(
        'encar-catalog',
        body: {'action': 'diagnostics'},
      );
      final root = Map<String, dynamic>.from(res.data as Map);
      if (root['success'] != true) {
        return (
          null,
          AppFailure(
            code: (root['errorCode'] ?? 'FORBIDDEN').toString(),
            message: (root['message'] ?? 'Diagnostics forbidden').toString(),
          ),
        );
      }
      return (Map<String, dynamic>.from(root['data'] as Map), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }
}
