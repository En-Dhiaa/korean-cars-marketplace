import '../../../../core/error/failures.dart';
import '../../../../core/network/api_client.dart';
import '../../cars/domain/entities/car_entity.dart';

class FavoritesRepository {
  final ApiClient _api;
  FavoritesRepository(this._api);

  Future<(List<CarSummary>, AppFailure?)> list() async {
    try {
      final res = await _api.dio.get('/api/favorites');
      final arr = (res.data['data'] as List? ?? const []);
      final items = arr.map((raw) {
        final j = Map<String, dynamic>.from(raw as Map);
        return CarSummary(
          id: (j['externalCarId'] ?? '').toString(),
          provider: (j['provider'] ?? 'EncarApi').toString(),
          title: (j['title'] ?? '').toString(),
          brand: (j['brand'] ?? '').toString(),
          model: (j['model'] ?? '').toString(),
          year: (j['year'] as num?)?.toInt(),
          priceKrw: (j['priceKrw'] as num?)?.toInt(),
          priceEur: (j['priceEur'] as num?)?.toDouble(),
          thumbnailUrl: j['thumbnailUrl']?.toString(),
          mileageKm: (j['mileageKm'] as num?)?.toInt(),
          fuelType: j['fuelType']?.toString(),
          transmission: j['transmission']?.toString(),
          isFavorite: true,
        );
      }).toList();
      return (items, null);
    } catch (e) {
      return (<CarSummary>[], _api.mapError(e));
    }
  }

  Future<AppFailure?> add(CarSummary car) async {
    try {
      await _api.dio.post('/api/favorites', data: {
        'externalCarId': car.id,
        'provider': car.provider,
        'title': car.title,
        'brand': car.brand,
        'model': car.model,
        'year': car.year,
        'priceKrw': car.priceKrw,
        'priceEur': car.priceEur,
        'thumbnailUrl': car.thumbnailUrl,
        'mileageKm': car.mileageKm,
        'fuelType': car.fuelType,
        'transmission': car.transmission,
      });
      return null;
    } catch (e) {
      return _api.mapError(e);
    }
  }

  Future<AppFailure?> remove(String externalCarId, String provider) async {
    try {
      await _api.dio.delete('/api/favorites/$externalCarId', queryParameters: {'provider': provider});
      return null;
    } catch (e) {
      return _api.mapError(e);
    }
  }
}
