import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/widgets/price_formatter.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../cubit/compare_cubit.dart';

class ComparePage extends StatelessWidget {
  const ComparePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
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
              title: l10n.isAr ? 'أضف سيارتين أو أكثر للمقارنة' : 'Add 2 or more cars to compare',
            );
          }

          final rows = [
            (l10n.isAr ? 'السعر' : 'Price', (c) => PriceFormatter.formatPrimary(currency: currency, krw: c.priceKrw, usd: c.priceUsd, eur: c.priceEur, yer: c.priceYer)),
            (l10n.isAr ? 'الموديل' : 'Model', (c) => '${c.brand} ${c.model}'),
            (l10n.year, (c) => c.year?.toString() ?? '—'),
            (l10n.mileage, (c) => PriceFormatter.formatMileage(c.mileageKm)),
            (l10n.engine, (c) => c.engineCc != null ? '${c.engineCc} cc' : (c.powerPs != null ? '${c.powerPs} PS' : '—')),
            (l10n.fuel, (c) => c.fuelType ?? '—'),
            (l10n.transmission, (c) => c.transmission ?? '—'),
          ];

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(16),
            child: DataTable(
              headingRowHeight: 130,
              columns: [
                DataColumn(label: Text(l10n.isAr ? 'المواصفة' : 'Spec', style: const TextStyle(fontWeight: FontWeight.w900))),
                ...state.cars.map(
                  (car) => DataColumn(
                    label: SizedBox(
                      width: 150,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (car.thumbnailUrl != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: CachedNetworkImage(imageUrl: car.thumbnailUrl!, height: 64, width: 120, fit: BoxFit.cover),
                            ),
                          const SizedBox(height: 6),
                          Text(car.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(Icons.close, size: 16, color: Colors.red),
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
                        DataCell(Text(r.$1, style: const TextStyle(fontWeight: FontWeight.w700))),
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
