import 'package:intl/intl.dart';

class SaudiImportBreakdown {
  final int? vehiclePriceKrw;
  final double vehiclePriceSar;
  final double exchangeRateKrwToSar;
  final String exchangeRateUpdatedAt;
  final double shippingFeeSar;
  final double customsDutyPercent;
  final double customsDutySar;
  final double vatPercent;
  final double vatSar;
  final double clearanceFeeSar;
  final double additionalFeesSar;
  final bool serviceMarginApplied;
  final double serviceMarginSar;
  final double totalEstimatedLandedSar;
  final String disclaimerAr;
  final String disclaimerEn;

  const SaudiImportBreakdown({
    this.vehiclePriceKrw,
    required this.vehiclePriceSar,
    required this.exchangeRateKrwToSar,
    required this.exchangeRateUpdatedAt,
    required this.shippingFeeSar,
    required this.customsDutyPercent,
    required this.customsDutySar,
    required this.vatPercent,
    required this.vatSar,
    required this.clearanceFeeSar,
    required this.additionalFeesSar,
    required this.serviceMarginApplied,
    required this.serviceMarginSar,
    required this.totalEstimatedLandedSar,
    required this.disclaimerAr,
    required this.disclaimerEn,
  });

  factory SaudiImportBreakdown.fromJson(Map<String, dynamic> j) {
    double d(String k, [double def = 0]) =>
        (j[k] as num?)?.toDouble() ?? double.tryParse((j[k] ?? '').toString()) ?? def;
    return SaudiImportBreakdown(
      vehiclePriceKrw: (j['vehiclePriceKrw'] as num?)?.toInt(),
      vehiclePriceSar: d('vehiclePriceSar'),
      exchangeRateKrwToSar: d('exchangeRateKrwToSar', 0.00279),
      exchangeRateUpdatedAt: (j['exchangeRateUpdatedAt'] ?? '').toString(),
      shippingFeeSar: d('shippingFeeSar', 4500),
      customsDutyPercent: d('customsDutyPercent', 5),
      customsDutySar: d('customsDutySar'),
      vatPercent: d('vatPercent', 15),
      vatSar: d('vatSar'),
      clearanceFeeSar: d('clearanceFeeSar', 1800),
      additionalFeesSar: d('additionalFeesSar', 1200),
      serviceMarginApplied: j['serviceMarginApplied'] == true,
      serviceMarginSar: d('serviceMarginSar'),
      totalEstimatedLandedSar: d('totalEstimatedLandedSar'),
      disclaimerAr: (j['disclaimerAr'] ??
              'تقدير استرشادي قابل للتحديث وفق قواعد الجمارك وضريبة القيمة المضافة 15% والشحن الحالية في المملكة العربية السعودية، ولا يُعد فاتورة رسمية حتى يصدر عرض السعر المعتمد.')
          .toString(),
      disclaimerEn: (j['disclaimerEn'] ??
              'Indicative estimate subject to Saudi customs, 15% VAT, and freight rules. Not an official invoice until confirmed by an official Koryana quote.')
          .toString(),
    );
  }

  static SaudiImportBreakdown calculateLocal({
    int? priceKrw,
    double? explicitSar,
    String? bodyType,
    double krwToSarRate = 0.00279,
    String updatedAt = '2026-12-19T12:00:00Z',
    double shippingSedanSar = 4500,
    double shippingSuvSar = 5200,
    double customsPercent = 5.0,
    double vatPercent = 15.0,
    double clearanceSar = 1800,
    double additionalSar = 1200,
    bool serviceMarginEnabled = true,
    double serviceFixedSar = 1500,
  }) {
    final carSar = explicitSar ??
        (priceKrw != null && krwToSarRate > 0 ? (priceKrw * krwToSarRate).roundToDouble() : 0);
    final bt = (bodyType ?? '').toUpperCase();
    final isLarge = bt.contains('SUV') ||
        bt.contains('RV') ||
        bt.contains('VAN') ||
        bt.contains('MPV') ||
        bt.contains('PICKUP');
    final ship = carSar > 0 ? (isLarge ? shippingSuvSar : shippingSedanSar) : 0.0;
    final cif = carSar + ship;
    final customs = carSar > 0 ? (cif * customsPercent / 100).roundToDouble() : 0.0;
    final vat = carSar > 0 ? ((cif + customs) * vatPercent / 100).roundToDouble() : 0.0;
    final clear = carSar > 0 ? clearanceSar : 0.0;
    final add = carSar > 0 ? additionalSar : 0.0;
    final margin = (carSar > 0 && serviceMarginEnabled) ? serviceFixedSar : 0.0;

    return SaudiImportBreakdown(
      vehiclePriceKrw: priceKrw,
      vehiclePriceSar: carSar,
      exchangeRateKrwToSar: krwToSarRate,
      exchangeRateUpdatedAt: updatedAt,
      shippingFeeSar: ship,
      customsDutyPercent: customsPercent,
      customsDutySar: customs,
      vatPercent: vatPercent,
      vatSar: vat,
      clearanceFeeSar: clear,
      additionalFeesSar: add,
      serviceMarginApplied: serviceMarginEnabled && margin > 0,
      serviceMarginSar: margin,
      totalEstimatedLandedSar: carSar + ship + customs + vat + clear + add + margin,
      disclaimerAr:
          'تقدير استرشادي قابل للتحديث وفق قواعد الجمارك وضريبة القيمة المضافة 15% والشحن الحالية في المملكة العربية السعودية، ولا يُعد فاتورة رسمية حتى يصدر عرض السعر المعتمد.',
      disclaimerEn:
          'Indicative estimate subject to Saudi customs, 15% VAT, and freight rules. Not an official invoice until confirmed by an official Koryana quote.',
    );
  }
}

class PriceFormatter {
  static final _fmt = NumberFormat('#,##0', 'en_US');

  static String formatKrw(int? krw) => krw == null ? '—' : '₩${_fmt.format(krw)}';

  static String formatSar(num? sar, {bool isAr = true}) {
    if (sar == null) return '—';
    return '${_fmt.format(sar.round())} ${isAr ? "ر.س" : "SAR"}';
  }

  static String formatPrimary({
    required String currency,
    bool isAr = true,
    double? sar,
    int? krw,
    double? usd,
    double? eur,
    double krwToSarRate = 0.00279,
  }) {
    final resolvedSar = sar ?? (krw != null ? (krw * krwToSarRate).roundToDouble() : null);
    switch (currency.toUpperCase()) {
      case 'SAR':
        if (resolvedSar != null) return formatSar(resolvedSar, isAr: isAr);
        break;
      case 'USD':
        if (usd != null) return '\$${_fmt.format(usd.round())}';
        break;
      case 'EUR':
        if (eur != null) return '€${_fmt.format(eur.round())}';
        break;
      case 'KRW':
        if (krw != null) return '₩${_fmt.format(krw)}';
        break;
    }
    if (resolvedSar != null) return formatSar(resolvedSar, isAr: isAr);
    return krw != null ? '₩${_fmt.format(krw)}' : '—';
  }

  static String formatMileage(int? km, {bool isAr = false}) =>
      km == null ? '—' : '${_fmt.format(km)} ${isAr ? "كم" : "km"}';
}
