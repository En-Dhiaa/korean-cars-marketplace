import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/widgets/price_formatter.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../cars/domain/entities/car_entity.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../cubit/compare_cubit.dart';

class ComparePage extends StatelessWidget {
  const ComparePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final isAr = l10n.isAr;
    final currency = context.watch<SettingsCubit>().state.currency;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.compare),
        actions: [
          TextButton(
            onPressed: () => context.read<CompareCubit>().clear(),
            child: Text(l10n.reset),
          ),
        ],
      ),
      body: BlocBuilder<CompareCubit, CompareState>(
        builder: (context, state) {
          if (state.cars.isEmpty) {
            return EmptyStateView(
              icon: Icons.compare_arrows_rounded,
              title: isAr
                  ? 'أضف سيارتين أو أكثر للمقارنة بين الأسعار والمواصفات'
                  : 'Add 2 or more vehicles to compare prices and specs',
            );
          }

          final rows = <(String, String Function(CarSummary))>[
            (
              isAr ? 'سعر السيارة' : 'Vehicle Price',
              (c) => PriceFormatter.formatPrimary(
                    currency: currency,
                    isAr: isAr,
                    sar: c.priceSar,
                    krw: c.priceKrw,
                    usd: c.priceUsd,
                    eur: c.priceEur,
                  ),
            ),
            (
              isAr ? 'واصل السعودية تقديرياً' : 'Est. Landed SA',
              (c) => PriceFormatter.formatSar(c.estimatedLandedSar, isAr: isAr),
            ),
            (isAr ? 'الموديل' : 'Model', (c) => '${c.localizedBrand(isAr)} ${c.model}'),
            (l10n.year, (c) => c.year?.toString() ?? '—'),
            (
              l10n.mileage,
              (c) => PriceFormatter.formatMileage(c.mileageKm, isAr: isAr),
            ),
            (
              l10n.engine,
              (c) => c.engineCc != null
                  ? '${c.engineCc} cc'
                  : (c.powerPs != null ? '${c.powerPs} PS' : '—'),
            ),
            (l10n.fuel, (c) => c.localizedFuel(isAr) ?? '—'),
            (l10n.transmission, (c) => c.localizedTransmission(isAr) ?? '—'),
          ];

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(16),
            child: DataTable(
              headingRowHeight: 132,
              columns: [
                DataColumn(
                  label: Text(
                    isAr ? 'المواصفة' : 'Spec',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                ...state.cars.map(
                  (car) => DataColumn(
                    label: SizedBox(
                      width: 155,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (car.thumbnailUrl != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: CachedNetworkImage(
                                imageUrl: car.thumbnailUrl!,
                                height: 64,
                                width: 120,
                                fit: BoxFit.cover,
                              ),
                            ),
                          const SizedBox(height: 6),
                          Text(
                            car.localizedTitle(isAr),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(Icons.close, size: 16, color: Colors.redAccent),
                            onPressed: () => context.read<CompareCubit>().remove(car.id),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              rows: rows
                  .map(
                    (r) => DataRow(
                      cells: [
                        DataCell(
                          Text(r.$1, style: const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                        ...state.cars.map((c) => DataCell(Text(r.$2(c)))),
                      ],
                    ),
                  )
                  .toList(),
            ),
          );
        },
      ),
    );
  }
}
