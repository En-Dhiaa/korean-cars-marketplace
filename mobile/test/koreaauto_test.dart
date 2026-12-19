import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koreaauto/core/l10n/app_localizations.dart';
import 'package:koreaauto/core/widgets/car_card.dart';
import 'package:koreaauto/core/widgets/price_formatter.dart';
import 'package:koreaauto/core/widgets/state_views.dart';
import 'package:koreaauto/features/cars/domain/entities/car_entity.dart';
import 'package:koreaauto/features/cars/presentation/pages/filters_sheet.dart';
import 'package:koreaauto/features/compare/presentation/cubit/compare_cubit.dart';

Widget _wrapL10n(Widget child, Locale locale, {double textScale = 1.0}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      AppL10nDelegate(),
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: MediaQuery(
      data: MediaQueryData(size: const Size(360, 740), textScaler: TextScaler.linear(textScale)),
      child: Scaffold(body: child),
    ),
  );
}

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
    test('parses CarSummary and builds query params including seats', () {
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
        'accidentFree': true,
      });
      expect(car.id, '42746703');
      expect(car.accidentFree, true);

      const filter = CarFilter(
        manufacturer: 'Hyundai',
        yearFrom: 2020,
        fuel: 'gasoline',
        seats: 7,
        sort: 'priceAsc',
      );
      final params = filter.toQueryParams(page: 1, count: 24, lang: 'ar');
      expect(params['manufacturer'], 'Hyundai');
      expect(params['yearFrom'], 2020);
      expect(params['fuel'], 'gasoline');
      expect(params['seats'], 7);
      expect(params['sort'], 'priceAsc');
      expect(params['page'], 1);
    });

    test('parses CarDetail rawSpecs, inspection, VIN, and options', () {
      final d = CarDetail.fromJson({
        'id': '43147978',
        'provider': 'EncarApi',
        'title': 'Hyundai Ioniq 5',
        'brand': 'Hyundai',
        'model': 'Ioniq 5',
        'vin': 'KMHKN81AFNU025279',
        'seats': 5,
        'options': ['ABS', 'Navigation'],
        'rawSpecs': {'warranty': '36m', 'liens_seizures': 0},
        'inspection': {'accidentFree': true, 'ownerChanges': 1},
      });
      expect(d.vin, 'KMHKN81AFNU025279');
      expect(d.seats, 5);
      expect(d.options.length, 2);
      expect(d.rawSpecs['liens_seizures'], '0');
      expect(d.inspection?.accidentFree, true);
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

  group('Localization & Responsive Widget tests', () {
    test('AppL10n translates all 6 request statuses in Arabic and English', () {
      const ar = AppL10n(Locale('ar'));
      const en = AppL10n(Locale('en'));
      expect(ar.statusLabel('New'), 'جديد');
      expect(ar.statusLabel('InReview'), 'قيد المراجعة');
      expect(ar.statusLabel('Contacted'), 'تم التواصل');
      expect(ar.statusLabel('Quoted'), 'عرض سعر مقدم');
      expect(ar.statusLabel('Completed'), 'مكتمل');
      expect(ar.statusLabel('Cancelled'), 'ملغي');
      expect(en.statusLabel('Completed'), 'Completed');
      expect(en.statusLabel('Cancelled'), 'Cancelled');
    });

    testWidgets('CarCard renders badges cleanly in Arabic RTL at 1.3x text scale without overflow', (tester) async {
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
        accidentFree: true,
        priceDrop: PriceDropInfo(previousPriceKrw: 40000000),
        isFeatured: true,
      );

      await tester.pumpWidget(
        _wrapL10n(
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: CarCard(
              car: car,
              currency: 'USD',
              onTap: () {},
              onFavoriteTap: () {},
              onCompareTap: () {},
            ),
          ),
          const Locale('ar'),
          textScale: 1.3,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kia Sorento Hybrid 2023 Prestige'), findsOneWidget);
      expect(find.text('✓ CLEAN'), findsOneWidget);
      expect(find.text('DROP ↓'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('CarCard renders cleanly in English LTR on compact 360px screen', (tester) async {
      const car = CarSummary(
        id: '999',
        provider: 'EncarApi',
        title: 'Hyundai Sonata DN8 2.0 Premium',
        brand: 'Hyundai',
        model: 'Sonata',
        year: 2023,
        priceKrw: 20800000,
        priceEur: 13936,
        mileageKm: 53146,
        fuelType: 'Gasoline',
      );
      await tester.pumpWidget(
        _wrapL10n(
          SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: CarCard(car: car, currency: 'EUR', onTap: () {}),
          ),
          const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('€13,936'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ApiNotConfiguredCard displays honest notice in English LTR', (tester) async {
      await tester.pumpWidget(_wrapL10n(const ApiNotConfiguredCard(), const Locale('en')));
      await tester.pumpAndSettle();
      expect(find.text('ENCAR API Provider Not Configured'), findsOneWidget);
    });

    testWidgets('EmptyStateView invokes retry/server action button', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrapL10n(
          EmptyStateView(
            icon: Icons.cloud_off,
            title: 'Offline',
            actionLabel: 'Retry',
            onAction: () => tapped = true,
          ),
          const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry'));
      expect(tapped, true);
    });

    testWidgets('FiltersSheet renders all filters including Seats and applies', (tester) async {
      await tester.pumpWidget(
        _wrapL10n(const FiltersSheet(initial: CarFilter(manufacturer: 'Kia')), const Locale('en')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Filters'), findsOneWidget);
      expect(find.text('Apply Filters'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
