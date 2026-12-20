import '../../../../core/error/failures.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../cars/domain/entities/car_entity.dart';

/// 100% Offline-First Local Favorites Repository.
/// Every favorite car (title, SAR/KRW price, year, mileage, fuel, transmission, thumbnail URL)
/// is saved directly on the phone so users can view & manage Favorites even in Airplane Mode.
class FavoritesRepository {
  final SecureStorageService _storage;
  FavoritesRepository(this._storage);

  Future<(List<CarSummary>, AppFailure?)> list() async {
    final rows = _storage.loadFavoritesJson();
    final items = rows
        .map((j) => CarSummary.fromJson({...j, 'isFavorite': true}))
        .toList();
    return (items, null);
  }

  Future<AppFailure?> add(CarSummary car) async {
    final rows = _storage.loadFavoritesJson();
    rows.removeWhere((e) => e['id']?.toString() == car.id);
    rows.insert(0, {
      ...car.toJson(),
      'isFavorite': true,
    });
    await _storage.saveFavoritesJson(rows);
    return null;
  }

  Future<AppFailure?> remove(String externalCarId, String provider) async {
    final rows = _storage.loadFavoritesJson();
    rows.removeWhere((e) => e['id']?.toString() == externalCarId);
    await _storage.saveFavoritesJson(rows);
    return null;
  }

  Future<CarSummary?> findById(String id) async {
    final rows = _storage.loadFavoritesJson();
    for (final r in rows) {
      if (r['id']?.toString() == id) {
        return CarSummary.fromJson({...r, 'isFavorite': true});
      }
    }
    return null;
  }
}
