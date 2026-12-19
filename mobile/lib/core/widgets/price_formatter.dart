import 'package:intl/intl.dart';

class PriceFormatter {
  static final _fmt = NumberFormat('#,##0', 'en_US');

  static String formatKrw(int? krw) => krw == null ? '—' : '₩${_fmt.format(krw)}';

  static String formatPrimary({
    required String currency,
    int? krw,
    double? usd,
    double? eur,
    double? yer,
  }) {
    switch (currency.toUpperCase()) {
      case 'EUR':
        if (eur != null) return '€${_fmt.format(eur.round())}';
        break;
      case 'YER':
        if (yer != null) return '${_fmt.format(yer.round())} YER';
        break;
      case 'KRW':
        if (krw != null) return '₩${_fmt.format(krw)}';
        break;
      default:
        if (usd != null) return '\$${_fmt.format(usd.round())}';
    }
    return krw != null ? '₩${_fmt.format(krw)}' : '—';
  }

  static String formatMileage(int? km) => km == null ? '—' : '${_fmt.format(km)} km';
}
