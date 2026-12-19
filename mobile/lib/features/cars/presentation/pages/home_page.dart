import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/car_card.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../compare/presentation/cubit/compare_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../domain/entities/car_entity.dart';
import '../cubit/cars_cubits.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final lang = context.read<SettingsCubit>().state.locale.languageCode;
    context.read<HomeCubit>().load(lang);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final settings = context.watch<SettingsCubit>().state;
    final favState = context.watch<FavoritesCubit>().state;
    final compareState = context.watch<CompareCubit>().state;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: AppTheme.accentGold, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.directions_car_filled_rounded, size: 20, color: AppTheme.navy),
            ),
            const SizedBox(width: 10),
            Text(l10n.appName),
          ],
        ),
        actions: [
          if (compareState.cars.isNotEmpty)
            Badge(
              label: Text('${compareState.cars.length}'),
              child: IconButton(
                icon: const Icon(Icons.compare_arrows_rounded),
                onPressed: () => context.push('/compare'),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            onPressed: () => context.push('/conversations'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<HomeCubit>().load(settings.locale.languageCode),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            // Hero search banner
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppTheme.navy, Color(0xFF1E3A8A)]),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.isAr ? 'استورد سيارتك من كوريا بكل ثقة' : 'Import Your Korean Car With Confidence',
                    style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 6),
                  Text(l10n.tagline, style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _searchCtrl,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (v) => context.go('/cars?q=${Uri.encodeComponent(v.trim())}'),
                    decoration: InputDecoration(
                      hintText: l10n.searchHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.tune_rounded),
                        onPressed: () => context.go('/cars'),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            BlocBuilder<HomeCubit, HomeState>(
              builder: (context, state) {
                if (state.loading) {
                  return const Padding(padding: EdgeInsets.all(16), child: CarListSkeleton(count: 3));
                }
                if (state.failure != null) {
                  return EmptyStateView(
                    icon: Icons.cloud_off_rounded,
                    title: state.failure!.message,
                    actionLabel: state.failure!.isNetworkError ? l10n.serverUrl : l10n.retry,
                    onAction: () {
                      if (state.failure!.isNetworkError) {
                        context.go('/profile');
                      } else {
                        context.read<HomeCubit>().load(settings.locale.languageCode);
                      }
                    },
                  );
                }

                final feed = state.feed;
                if (feed == null) return const SizedBox.shrink();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Brands horizontal chips
                    if (feed.brands.isNotEmpty) ...[
                      _sectionHeader(l10n.browseByBrand, null),
                      SizedBox(
                        height: 46,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: feed.brands.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, i) {
                            final b = feed.brands[i];
                            return ActionChip(
                              label: Text(l10n.isAr ? b.displayNameAr : b.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                              onPressed: () => context.go('/cars?brand=${Uri.encodeComponent(b.name)}'),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    if (!feed.isProviderConfigured || feed.providerErrorCode != null)
                      ApiNotConfiguredCard(
                        customNotice: feed.providerNotice,
                        onRetry: () => context.read<HomeCubit>().load(settings.locale.languageCode),
                      )
                    else ...[
                      if (feed.isStale && feed.providerNotice != null)
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(12)),
                          child: Text(feed.providerNotice!, style: const TextStyle(fontSize: 12, color: Color(0xFF92400E))),
                        ),
                      if (feed.featured.isNotEmpty)
                        _horizontalSection(context, l10n.featuredCars, feed.featured, settings.currency, favState, compareState),
                      if (feed.specialOffers.isNotEmpty)
                        _horizontalSection(context, l10n.specialOffers, feed.specialOffers, settings.currency, favState, compareState),
                      if (feed.mostViewed.isNotEmpty)
                        _horizontalSection(context, l10n.mostViewed, feed.mostViewed, settings.currency, favState, compareState),
                      if (feed.latest.isNotEmpty) ...[
                        _sectionHeader(l10n.recentlyAdded, () => context.go('/cars')),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            children: feed.latest.take(6).map((car) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: CarCard(
                                  car: car,
                                  currency: settings.currency,
                                  isFavorite: favState.isFavorite(car.id),
                                  isInCompare: compareState.contains(car.id),
                                  onTap: () => context.push('/car/${car.id}'),
                                  onFavoriteTap: () => _toggleFav(context, car),
                                  onCompareTap: () => context.read<CompareCubit>().toggle(car),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ],

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => context.go('/cars'),
                          icon: const Icon(Icons.explore_rounded),
                          label: Text(l10n.viewAll),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _horizontalSection(
    BuildContext context,
    String title,
    List<CarSummary> cars,
    String currency,
    FavoritesState favState,
    CompareState compareState,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(title, () => context.go('/cars')),
        SizedBox(
          height: 365,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: cars.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final car = cars[i];
              return CarCard(
                width: 268,
                car: car,
                currency: currency,
                isFavorite: favState.isFavorite(car.id),
                isInCompare: compareState.contains(car.id),
                onTap: () => context.push('/car/${car.id}'),
                onFavoriteTap: () => _toggleFav(context, car),
                onCompareTap: () => context.read<CompareCubit>().toggle(car),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _sectionHeader(String title, VoidCallback? onSeeAll) {
    final l10n = AppL10n.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          if (onSeeAll != null)
            TextButton(onPressed: onSeeAll, child: Text(l10n.isAr ? 'الكل' : 'See all')),
        ],
      ),
    );
  }

  void _toggleFav(BuildContext context, CarSummary car) {
    if (!context.read<AuthCubit>().state.isAuthenticated) {
      context.push('/login');
      return;
    }
    context.read<FavoritesCubit>().toggle(car);
  }
}
