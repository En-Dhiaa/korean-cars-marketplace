import '../../../../core/error/failures.dart';
import '../../../../core/network/api_client.dart';
import '../../cars/domain/entities/car_entity.dart';

class FavoritesRepository {
  final ApiClient _api;
  FavoritesRepository(this._api);

  Future<(List<CarSummary>, AppFailure?)> list() async {
    final uid = _api.isInitialized ? _api.client.auth.currentUser?.id : null;
    if (uid == null) return (<CarSummary>[], null);

    try {
      final rows = await _api.client
          .from('favorites')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: false);

      final items = rows.map<CarSummary>((j) {
        return CarSummary(
          id: (j['external_car_id'] ?? '').toString(),
          provider: (j['provider'] ?? 'EncarApi').toString(),
          sourceBadge: j['provider'] == 'LocalShowroom' ? 'LocalShowroom' : 'ENCAR Korea',
          title: (j['title'] ?? '').toString(),
          titleAr: (j['title'] ?? '').toString(),
          brand: (j['brand'] ?? '').toString(),
          brandAr: (j['brand'] ?? '').toString(),
          model: (j['model'] ?? '').toString(),
          year: (j['year'] as num?)?.toInt(),
          priceKrw: (j['price_krw'] as num?)?.toInt(),
          priceSar: (j['price_sar'] as num?)?.toDouble(),
          thumbnailUrl: j['thumbnail_url']?.toString(),
          mileageKm: (j['mileage_km'] as num?)?.toInt(),
          fuelType: j['fuel_type']?.toString(),
          transmission: j['transmission']?.toString(),
          bodyType: j['body_type']?.toString(),
          engineCc: (j['engine_cc'] as num?)?.toInt(),
          isFavorite: true,
        );
      }).toList();
      return (items, null);
    } catch (e) {
      return (<CarSummary>[], _api.mapError(e));
    }
  }

  Future<AppFailure?> add(CarSummary car) async {
    final uid = _api.isInitialized ? _api.client.auth.currentUser?.id : null;
    if (uid == null) {
      return const AppFailure(code: 'UNAUTHORIZED', message: 'Sign in required');
    }
    try {
      await _api.client.from('favorites').upsert(
        {
          'user_id': uid,
          'external_car_id': car.id,
          'provider': car.provider,
          'title': car.title,
          'brand': car.brand,
          'model': car.model,
          'year': car.year,
          'price_krw': car.priceKrw,
          'price_sar': car.priceSar,
          'thumbnail_url': car.thumbnailUrl,
          'mileage_km': car.mileageKm,
          'fuel_type': car.fuelType,
          'transmission': car.transmission,
          'body_type': car.bodyType,
          'engine_cc': car.engineCc,
        },
        onConflict: 'user_id,provider,external_car_id',
      );
      return null;
    } catch (e) {
      return _api.mapError(e);
    }
  }

  Future<AppFailure?> remove(String externalCarId, String provider) async {
    final uid = _api.isInitialized ? _api.client.auth.currentUser?.id : null;
    if (uid == null) return null;
    try {
      await _api.client
          .from('favorites')
          .delete()
          .eq('user_id', uid)
          .eq('provider', provider)
          .eq('external_car_id', externalCarId);
      return null;
    } catch (e) {
      return _api.mapError(e);
    }
  }
}
