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

class CarsRepository {
  final ApiClient _api;
  CarsRepository(this._api);

  Future<(HomeFeed?, AppFailure?)> getHomeFeed(String lang) async {
    try {
      final res = await _api.dio.get('/api/cars/home', queryParameters: {'lang': lang});
      return (HomeFeed.fromJson(Map<String, dynamic>.from(res.data['data'] as Map)), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<(CarsPageResult?, AppFailure?)> searchCars(CarFilter filter, {int page = 0, int count = 24, String lang = 'ar'}) async {
    try {
      final res = await _api.dio.get('/api/cars', queryParameters: filter.toQueryParams(page: page, count: count, lang: lang));
      final d = Map<String, dynamic>.from(res.data['data'] as Map);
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
    try {
      final res = await _api.dio.get('/api/cars/$id', queryParameters: {'lang': lang});
      return (CarDetail.fromJson(Map<String, dynamic>.from(res.data['data'] as Map)), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<List<String>> getSearchHistory() async {
    try {
      final res = await _api.dio.get('/api/search-history');
      final list = (res.data['data'] as List? ?? const []);
      return list
          .map((e) => (e as Map)['queryText']?.toString() ?? '')
          .where((q) => q.trim().isNotEmpty)
          .toSet()
          .take(10)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> clearSearchHistory() async {
    try {
      await _api.dio.delete('/api/search-history');
    } catch (_) {}
  }
}
