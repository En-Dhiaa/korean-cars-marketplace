import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koreaauto/core/services/encar_mapper.dart';
import 'package:koreaauto/core/storage/secure_storage_service.dart';
import 'package:koreaauto/features/cars/domain/entities/car_entity.dart';
import 'package:koreaauto/features/favorites/data/favorites_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('EncarMapper parses live encar-api.com schema (10,000 KRW unit, FormYear, Photos, Arabic)', () {
    final liveSample = <String, dynamic>{
      'Id': '42893984',
      'Photo': '/carpicture09/pic4289/42893984_',
      'Photos': [
        {'type': '003', 'location': '/carpicture09/pic4289/42893984_003.jpg', 'ordering': 3},
        {'type': '001', 'location': '/carpicture09/pic4289/42893984_027.jpg', 'ordering': 1},
      ],
      'Manufacturer': '미니',
      'Model': '쿠퍼 일렉트릭 4세대',
      'Badge': 'SE 페이버드',
      'FuelType': '전기',
      'Year': 202412,
      'FormYear': '2024',
      'Mileage': 9857,
      'Price': 3530,
      'displacementCc': 0,
      'en': {
        'manufacturer': 'Mini',
        'model': 'Cooper Electric 4th Gen',
        'badge': 'SE Favoured',
        'title': 'Mini Cooper Electric 4th Gen SE Favoured',
        'fuelType': 'Electric',
        'region': 'Seoul',
      },
      'priceDrop': {'previousPrice': 3650, 'droppedAt': '2026-11-25T01:16:08.541Z'},
    };

    final car = EncarMapper.mapSummary(
      liveSample,
      krwToSarRate: 0.00279,
      krwToUsdRate: 0.000744,
      krwToEurRate: 0.000695,
      fxUpdatedAt: '2026-12-20T00:00:00Z',
    )!;

    expect(car.id, '42893984');
    expect(car.year, 2024);
    expect(car.registrationMonth, '2024-12');
    expect(car.priceKrw, 35300000);
    expect(car.priceSar, (35300000 * 0.00279).roundToDouble());
    expect(car.photos.first, 'https://ci.encar.com/carpicture09/pic4289/42893984_027.jpg');
    expect(car.photos[1], 'https://ci.encar.com/carpicture09/pic4289/42893984_003.jpg');
    expect(car.fuelTypeAr, 'كهربائي');
    expect(car.priceDrop?.previousPriceKrw, 36500000);
  });

  test('FavoritesRepository persists full vehicle data offline on phone', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = SecureStorageService(const FlutterSecureStorage(), prefs);
    final repo = FavoritesRepository(storage);

    const car = CarSummary(
      id: '42893984',
      provider: 'EncarApi',
      title: 'Hyundai Sonata 2024',
      titleAr: 'هيونداي Sonata 2024',
      brand: 'Hyundai',
      brandAr: 'هيونداي',
      model: 'Sonata',
      year: 2024,
      priceKrw: 28000000,
      priceSar: 78120,
      estimatedLandedSar: 103450,
      mileageKm: 12000,
      fuelType: 'Gasoline',
      fuelTypeAr: 'بنزين',
      transmission: 'Automatic',
      transmissionAr: 'أوتوماتيك',
      thumbnailUrl: 'https://ci.encar.com/carpicture09/pic4289/42893984_027.jpg',
    );

    await repo.add(car);
    final (loaded, err) = await repo.list();
    expect(err, isNull);
    expect(loaded.length, 1);
    expect(loaded.first.id, '42893984');
    expect(loaded.first.priceSar, 78120);
    expect(loaded.first.estimatedLandedSar, 103450);
    expect(loaded.first.isFavorite, isTrue);

    await repo.remove('42893984', 'EncarApi');
    final (afterRemove, _) = await repo.list();
    expect(afterRemove, isEmpty);
  });
}
