import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../features/cars/domain/entities/car_entity.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'price_formatter.dart';

class CarCard extends StatelessWidget {
  final CarSummary car;
  final String currency;
  final VoidCallback onTap;
  final VoidCallback? onFavoriteTap;
  final bool isFavorite;
  final VoidCallback? onCompareTap;
  final bool isInCompare;
  final double? width;

  const CarCard({
    super.key,
    required this.car,
    required this.currency,
    required this.onTap,
    this.onFavoriteTap,
    this.isFavorite = false,
    this.onCompareTap,
    this.isInCompare = false,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppL10n.of(context);
    final isAr = l10n.isAr;

    final priceText = PriceFormatter.formatPrimary(
      currency: currency,
      isAr: isAr,
      sar: car.priceSar,
      krw: car.priceKrw,
      usd: car.priceUsd,
      eur: car.priceEur,
      krwToSarRate: car.exchangeRateKrwToSar,
    );

    final isLocalShowroom = car.sourceBadge == 'LocalShowroom' || car.provider == 'LocalShowroom';

    return SizedBox(
      width: width,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (car.thumbnailUrl != null && car.thumbnailUrl!.isNotEmpty)
                      CachedNetworkImage(
                        imageUrl: car.thumbnailUrl!,
                        fit: BoxFit.cover,
                        memCacheWidth: 720,
                        maxWidthDiskCache: 1000,
                        placeholder: (_, _) => Container(
                          color: theme.brightness == Brightness.dark
                              ? const Color(0xFF1E293B)
                              : const Color(0xFFE2E8F0),
                          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                        ),
                        errorWidget: (_, _, _) => _imageFallback(),
                      )
                    else
                      _imageFallback(),
                    // Source badge (clearly distinguishes ENCAR Korea vs Local Saudi Showroom)
                    PositionedDirectional(
                      top: 10,
                      start: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isLocalShowroom
                              ? AppTheme.primaryEmerald
                              : AppTheme.navy.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isLocalShowroom
                              ? (isAr ? '🇸🇦 المعرض السعودي' : '🇸🇦 Saudi Showroom')
                              : (car.isFeatured
                                  ? (isAr ? '★ مميزة • كوريا' : '★ Featured • Korea')
                                  : 'ENCAR Korea'),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    if (car.accidentFree == true)
                      PositionedDirectional(
                        bottom: 10,
                        end: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF059669),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isAr ? '✓ نظيفة' : '✓ CLEAN',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    if (car.priceDrop != null)
                      PositionedDirectional(
                        bottom: 10,
                        start: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isAr ? 'تخفيض ↓' : 'PRICE DROP ↓',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    PositionedDirectional(
                      top: 8,
                      end: 8,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (onCompareTap != null)
                            _iconCircle(
                              icon: isInCompare
                                  ? Icons.compare_arrows_rounded
                                  : Icons.balance_rounded,
                              color: isInCompare ? AppTheme.primaryEmerald : Colors.black54,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                onCompareTap!();
                              },
                            ),
                          if (onFavoriteTap != null) ...[
                            const SizedBox(width: 6),
                            AnimatedScale(
                              scale: isFavorite ? 1.12 : 1.0,
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutBack,
                              child: _iconCircle(
                                icon: isFavorite
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                color: isFavorite ? const Color(0xFFE11D48) : Colors.black54,
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  onFavoriteTap!();
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (car.brand.isNotEmpty)
                          Expanded(
                            child: Text(
                              car.localizedBrand(isAr),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        if (car.year != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${car.year}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      car.localizedTitle(isAr),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (car.mileageKm != null)
                          _specChip(
                            context,
                            Icons.speed_rounded,
                            PriceFormatter.formatMileage(car.mileageKm, isAr: isAr),
                          ),
                        if (car.localizedFuel(isAr) != null &&
                            car.localizedFuel(isAr)!.isNotEmpty)
                          _specChip(
                            context,
                            Icons.local_gas_station_rounded,
                            car.localizedFuel(isAr)!,
                          ),
                        if (car.localizedTransmission(isAr) != null &&
                            car.localizedTransmission(isAr)!.isNotEmpty)
                          _specChip(
                            context,
                            Icons.settings_rounded,
                            car.localizedTransmission(isAr)!,
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                priceText,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              if (car.estimatedLandedSar != null && !isLocalShowroom)
                                Text(
                                  '${isAr ? "واصل السعودية ~" : "Landed SA ~"} ${PriceFormatter.formatSar(car.estimatedLandedSar, isAr: isAr)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primaryEmerald,
                                  ),
                                )
                              else if (currency != 'KRW' && car.priceKrw != null)
                                Text(
                                  PriceFormatter.formatKrw(car.priceKrw),
                                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                                ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: theme.brightness == Brightness.dark
                                ? AppTheme.navy
                                : Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconCircle({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color.withValues(alpha: 0.88),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(icon, size: 18, color: Colors.white),
        ),
      ),
    );
  }

  Widget _specChip(BuildContext context, IconData icon, String label) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E3463) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppTheme.metallicSilver),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _imageFallback() => Container(
        color: const Color(0xFF1E293B),
        child: const Center(
          child: Icon(Icons.directions_car_rounded, size: 48, color: Color(0xFF94A3B8)),
        ),
      );
}
