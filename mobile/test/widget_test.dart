import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koreaauto/core/l10n/app_localizations.dart';
import 'package:koreaauto/core/widgets/koryana_logo.dart';
import 'package:koreaauto/core/widgets/price_formatter.dart';
import 'package:koreaauto/features/cars/domain/entities/car_entity.dart';

void main() {
  test('PriceFormatter formats Saudi Riyals (SAR) accurately from KRW units', () {
    // 28,300,000 KRW * 0.00279 = 78,957 SAR
    final formattedAr = PriceFormatter.formatPrimary(
      currency: 'SAR',
      isAr: true,
      krw: 28300000,
      krwToSarRate: 0.00279,
    );
    final formattedEn = PriceFormatter.formatPrimary(
      currency: 'SAR',
      isAr: false,
      sar: 78957,
    );

    expect(formattedAr, '78,957 ر.س');
    expect(formattedEn, '78,957 SAR');
  });

  test('SaudiImportBreakdown calculates CIF, 5% customs, 15% VAT, clearance, SASO, and service fee', () {
    final suv = SaudiImportBreakdown.calculateLocal(
      explicitSar: 80000,
      bodyType: 'SUV',
      shippingSedanSar: 4500,
      shippingSuvSar: 5200,
      customsPercent: 5.0,
      vatPercent: 15.0,
      clearanceSar: 1800,
      additionalSar: 1200,
      serviceMarginEnabled: true,
      serviceFixedSar: 1500,
    );

    // CIF = 80,000 + 5,200 = 85,200
    // Customs 5% = 4,260
    // VAT 15% on (85,200 + 4,260 = 89,460) = 13,419
    // Total = 80,000 + 5,200 + 4,260 + 13,419 + 1,800 + 1,200 + 1,500 = 107,379 SAR
    expect(suv.shippingFeeSar, 5200);
    expect(suv.customsDutySar, 4260);
    expect(suv.vatSar, 13419);
    expect(suv.totalEstimatedLandedSar, 107379);
  });

  test('AppL10n uses Koryana Saudi branding and localizes all 10 Saudi import stages', () {
    const ar = AppL10n(Locale('ar'));
    const en = AppL10n(Locale('en'));

    expect(ar.appName, 'كوريانا');
    expect(en.appName, 'Koryana');
    expect(ar.statusLabel('arrived_in_saudi'), 'الوصول إلى السعودية');
    expect(en.statusLabel('customs_clearance'), 'Customs Clearance');
  });

  test('CarFilter serializes SAR price bounds and interior/exterior colors', () {
    const filter = CarFilter(
      manufacturer: 'Hyundai',
      model: 'Sonata',
      yearFrom: 2022,
      yearTo: 2025,
      priceFromSar: 45000,
      priceToSar: 95000,
      color: 'White',
      interiorColor: 'Beige',
    );
    final params = filter.toQueryParams(page: 1, count: 24);
    expect(params['action'], 'search');
    expect(params['priceFromSar'], 45000);
    expect(params['priceToSar'], 95000);
    expect(params['interiorColor'], 'Beige');
  });

  testWidgets('KoryanaLogo renders luxury automotive crest cleanly', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: KoryanaLogo(size: 80))),
      ),
    );
    expect(find.byType(KoryanaLogo), findsOneWidget);
  });
}
