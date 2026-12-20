import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/widgets/car_card.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../cubit/favorites_cubit.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});
  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  @override
  void initState() {
    super.initState();
    context.read<FavoritesCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final settings = context.watch<SettingsCubit>().state;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navFavorites),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 14),
            child: Chip(
              visualDensity: VisualDensity.compact,
              avatar: const Icon(Icons.offline_pin_rounded, size: 16),
              label: Text(
                l10n.isAr ? 'محفوظة بدون إنترنت' : 'Offline Saved',
                style: const TextStyle(fontSize: 11),
              ),
            ),
          ),
        ],
      ),
      body: BlocBuilder<FavoritesCubit, FavoritesState>(
        builder: (context, state) {
          if (state.loading && state.items.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: CarListSkeleton(count: 3),
            );
          }
          if (state.items.isEmpty) {
            return EmptyStateView(
              icon: Icons.favorite_outline_rounded,
              title: l10n.emptyFavorites,
              subtitle: l10n.isAr
                  ? 'كل سيارة تضيفها للمفضلة تُحفظ مباشرة داخل هاتفك وتعمل حتى بدون اتصال بالإنترنت.'
                  : 'Every car you favorite is stored directly on your phone and works offline.',
              actionLabel: l10n.viewAll,
              onAction: () => context.go('/cars'),
            );
          }
          return RefreshIndicator(
            onRefresh: () => context.read<FavoritesCubit>().load(),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 108),
              itemCount: state.items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (_, i) {
                final car = state.items[i];
                return CarCard(
                  car: car,
                  currency: settings.currency,
                  isFavorite: true,
                  onTap: () => context.push('/car/${car.id}'),
                  onFavoriteTap: () => context.read<FavoritesCubit>().toggle(car),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
