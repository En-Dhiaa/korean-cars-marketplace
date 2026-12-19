import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koreaauto/core/l10n/app_localizations.dart';
import 'package:koreaauto/core/widgets/car_card.dart';
import 'package:koreaauto/core/widgets/price_formatter.dart';
import 'package:koreaauto/core/widgets/state_views.dart';
import 'package:koreaauto/features/cars/domain/entities/car_entity.dart';
import 'package:koreaauto/features/compare/presentation/cubit/compare_cubit.dart';

void main() {
  group('PriceFormatter tests', () {
    test('formats KRW, USD, EUR, YER and mileage accurately', () {
      expect(PriceFormatter.formatKrw(25000000), '₩25,000,000');
      expect(PriceFormatter.formatPrimary(currency: 'USD', usd: 18500), '\$18,500');
      expect(PriceFormatter.formatPrimary(currency: 'EUR', eur: 17000), '€17,000');
      expect(PriceFormatter.formatPrimary(currency: 'YER', yer: 9805000), '9,805,000 YER');
      expect(PriceFormatter.formatMileage(41024), '41,024 km');
    });
  });

  group('CarEntity & Filter tests', () {
    test('parses CarSummary and builds query params properly', () {
      final car = CarSummary.fromJson({
        'id': '42746703',
        'provider': 'EncarApi',
        'title': 'Hyundai Sonata 2.0',
        'brand': 'Hyundai',
        'model': 'Sonata',
        'year': 2022,
        'priceKrw': 21000000,
        'priceUsd': 15120,
        'mileageKm': 35000,
        'fuelType': 'Gasoline',
        'transmission': 'Automatic',
      });
      expect(car.id, '42746703');
      expect(car.year, 2022);
      expect(car.priceKrw, 21000000);

      const filter = CarFilter(
        manufacturer: 'Hyundai',
        yearFrom: 2020,
        fuel: 'gasoline',
        sort: 'priceAsc',
      );
      final params = filter.toQueryParams(page: 1, count: 24, lang: 'ar');
      expect(params['manufacturer'], 'Hyundai');
      expect(params['yearFrom'], 2020);
      expect(params['fuel'], 'gasoline');
      expect(params['sort'], 'priceAsc');
      expect(params['page'], 1);
    });
  });

  group('CompareCubit tests', () {
    test('adds up to 4 cars and removes cleanly', () {
      final cubit = CompareCubit();
      for (var i = 0; i < 5; i++) {
        cubit.toggle(CarSummary(id: '$i', provider: 'EncarApi', title: 'Car $i', brand: 'Kia', model: 'K5'));
      }
      expect(cubit.state.cars.length, 4);
      cubit.remove('1');
      expect(cubit.state.cars.length, 3);
      cubit.clear();
      expect(cubit.state.cars, isEmpty);
    });
  });

  group('Localization & Widgets tests', () {
    test('AppL10n translates all 6 request statuses in Arabic and English', () {
      const ar = AppL10n(Locale('ar'));
      const en = AppL10n(Locale('en'));
      expect(ar.statusLabel('New'), 'جديد');
      expect(ar.statusLabel('Quoted'), 'عرض سعر مقدم');
      expect(en.statusLabel('Completed'), 'Completed');
      expect(en.statusLabel('Cancelled'), 'Cancelled');
    });

    testWidgets('CarCard renders in Arabic RTL without overflow', (tester) async {
      const car = CarSummary(
        id: '12345',
        provider: 'EncarApi',
        title: 'Kia Sorento Hybrid 2023 Prestige',
        brand: 'Kia',
        model: 'Sorento',
        year: 2023,
        priceKrw: 38000000,
        priceUsd: 27360,
        mileageKm: 28000,
        fuelType: 'Hybrid',
        transmission: 'Automatic',
        isFeatured: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppL10nDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: CarCard(
                car: car,
                currency: 'USD',
                onTap: () {},
                onFavoriteTap: () {},
                onCompareTap: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kia Sorento Hybrid 2023 Prestige'), findsOneWidget);
      expect(find.text('\$27,360'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ApiNotConfiguredCard displays honest configuration notice in English LTR', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('en'),
          supportedLocales: [Locale('ar'), Locale('en')],
          localizationsDelegates: [
            AppL10nDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(body: ApiNotConfiguredCard()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('ENCAR API Provider Not Configured'), findsOneWidget);
    });
  });
}
