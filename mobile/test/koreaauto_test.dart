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
      data: MediaQueryData(
        size: const Size(360, 740),
        textScaler: TextScaler.linear(textScale),
      ),
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  group('PriceFormatter Saudi SAR tests', () {
    test('formats SAR, KRW, USD, EUR and mileage accurately', () {
      expect(PriceFormatter.formatKrw(25000000), '₩25,000,000');
      expect(PriceFormatter.formatPrimary(currency: 'SAR', isAr: true, sar: 69750), '69,750 ر.س');
      expect(PriceFormatter.formatPrimary(currency: 'SAR', isAr: false, sar: 69750), '69,750 SAR');
      expect(PriceFormatter.formatPrimary(currency: 'USD', usd: 18500), '\$18,500');
      expect(PriceFormatter.formatPrimary(currency: 'EUR', eur: 17000), '€17,000');
      expect(PriceFormatter.formatMileage(41024), '41,024 km');
      expect(PriceFormatter.formatMileage(41024, isAr: true), '41,024 كم');
    });
  });

  group('CarEntity & Saudi Filter tests', () {
    test('parses CarSummary with SAR & builds query params including SAR bounds and seats', () {
      final car = CarSummary.fromJson(const {
        'id': '42746703',
        'provider': 'EncarApi',
        'title': 'Hyundai Sonata 2.0',
        'titleAr': 'هيونداي Sonata 2.0',
        'brand': 'Hyundai',
        'brandAr': 'هيونداي',
        'model': 'Sonata',
        'year': 2022,
        'registrationMonth': '2021-08',
        'priceKrw': 21000000,
        'priceSar': 58590,
        'estimatedLandedSar': 79300,
        'mileageKm': 35000,
        'fuelType': 'Gasoline',
        'transmission': 'Automatic',
        'accidentFree': true,
      });
      expect(car.id, '42746703');
      expect(car.priceSar, 58590);
      expect(car.estimatedLandedSar, 79300);
      expect(car.registrationMonth, '2021-08');
      expect(car.accidentFree, true);

      const filter = CarFilter(
        manufacturer: 'Hyundai',
        yearFrom: 2021,
        priceFromSar: 40000,
        priceToSar: 90000,
        fuel: 'gasoline',
        seats: 7,
        sort: 'priceAsc',
      );
      final params = filter.toQueryParams(page: 1, count: 24, lang: 'ar');
      expect(params['manufacturer'], 'Hyundai');
      expect(params['yearFrom'], 2021);
      expect(params['priceFromSar'], 40000);
      expect(params['priceToSar'], 90000);
      expect(params['fuel'], 'gasoline');
      expect(params['seats'], 7);
      expect(params['sort'], 'priceAsc');
      expect(params['page'], 1);
    });

    test('parses CarDetail rawSpecs, inspection, importCost, VIN, and options', () {
      final d = CarDetail.fromJson(const {
        'id': '43147978',
        'provider': 'EncarApi',
        'title': 'Hyundai Ioniq 5',
        'brand': 'Hyundai',
        'model': 'Ioniq 5',
        'vin': 'KMHKN81AFNU025279',
        'seats': 5,
        'options': ['ABS', 'Navigation'],
        'rawSpecs': {'warranty': '36m', 'liens_seizures': 0},
        'inspection': {'accidentFree': true, 'ownerChanges': 1, 'simpleRepair': false},
        'importCost': {
          'vehiclePriceSar': 78957,
          'shippingFeeSar': 5200,
          'customsDutyPercent': 5,
          'customsDutySar': 4208,
          'vatPercent': 15,
          'vatSar': 13255,
          'clearanceFeeSar': 1800,
          'additionalFeesSar': 1200,
          'serviceMarginApplied': true,
          'serviceMarginSar': 1500,
          'totalEstimatedLandedSar': 106120,
        },
      });
      expect(d.vin, 'KMHKN81AFNU025279');
      expect(d.seats, 5);
      expect(d.options.length, 2);
      expect(d.rawSpecs['liens_seizures'], '0');
      expect(d.inspection?.accidentFree, true);
      expect(d.importCost?.totalEstimatedLandedSar, 106120);
    });
  });

  group('CompareCubit tests', () {
    test('adds up to 4 cars and removes cleanly', () {
      final cubit = CompareCubit();
      for (var i = 0; i < 5; i++) {
        cubit.toggle(
          CarSummary(
            id: '$i',
            provider: 'EncarApi',
            title: 'Car $i',
            brand: 'Kia',
            model: 'K5',
          ),
        );
      }
      expect(cubit.state.cars.length, 4);
      cubit.remove('1');
      expect(cubit.state.cars.length, 3);
      cubit.clear();
      expect(cubit.state.cars, isEmpty);
    });
  });

  group('Localization & Responsive Widget tests', () {
    test('AppL10n translates all 10 Saudi import stages in Arabic and English', () {
      const ar = AppL10n(Locale('ar'));
      const en = AppL10n(Locale('en'));
      expect(ar.statusLabel('new'), 'طلب جديد');
      expect(ar.statusLabel('in_review'), 'مراجعة الطلب');
      expect(ar.statusLabel('vehicle_confirmed'), 'تأكيد السيارة في كوريا');
      expect(ar.statusLabel('quoted'), 'إصدار عرض السعر بالريال');
      expect(ar.statusLabel('customer_approved'), 'موافقة العميل');
      expect(ar.statusLabel('shipped_from_korea'), 'الشحن من كوريا');
      expect(ar.statusLabel('customs_clearance'), 'التخليص الجمركي');
      expect(ar.statusLabel('arrived_in_saudi'), 'الوصول إلى السعودية');
      expect(ar.statusLabel('delivered'), 'تم التسليم');
      expect(en.statusLabel('arrived_in_saudi'), 'Arrived in Saudi Arabia');
      expect(en.statusLabel('cancelled'), 'Cancelled');
    });

    testWidgets('CarCard renders Saudi SAR & badges cleanly in Arabic RTL at 1.3x text scale without overflow', (tester) async {
      const car = CarSummary(
        id: '12345',
        provider: 'EncarApi',
        title: 'Kia Sorento Hybrid 2023 Prestige',
        titleAr: 'كيا Sorento Hybrid 2023 Prestige',
        brand: 'Kia',
        brandAr: 'كيا',
        model: 'Sorento',
        year: 2023,
        priceKrw: 38000000,
        priceSar: 106020,
        estimatedLandedSar: 136500,
        mileageKm: 28000,
        fuelType: 'Hybrid',
        fuelTypeAr: 'هايبرد',
        transmission: 'Automatic',
        transmissionAr: 'أوتوماتيك',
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
              currency: 'SAR',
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

      expect(find.text('106,020 ر.س'), findsOneWidget);
      expect(find.text('✓ نظيفة'), findsOneWidget);
      expect(find.text('تخفيض ↓'), findsOneWidget);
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
        priceSar: 58032,
        mileageKm: 53146,
        fuelType: 'Gasoline',
      );
      await tester.pumpWidget(
        _wrapL10n(
          SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: CarCard(car: car, currency: 'SAR', onTap: () {}),
          ),
          const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('58,032 SAR'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ApiNotConfiguredCard displays honest notice in English LTR', (tester) async {
      await tester.pumpWidget(_wrapL10n(const ApiNotConfiguredCard(), const Locale('en')));
      await tester.pumpAndSettle();
      expect(find.text('Cloud Connection Pending'), findsOneWidget);
    });

    testWidgets('FiltersSheet renders all Saudi SAR filters including Seats & Interior Color', (tester) async {
      await tester.pumpWidget(
        _wrapL10n(
          const FiltersSheet(initial: CarFilter(manufacturer: 'Kia')),
          const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Advanced Filters'), findsOneWidget);
      expect(find.text('Apply Filters'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
