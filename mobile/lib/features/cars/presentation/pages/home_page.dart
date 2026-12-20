import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/car_card.dart';
import '../../../../core/widgets/koryana_logo.dart';
import '../../../../core/widgets/price_formatter.dart';
import '../../../../core/widgets/state_views.dart';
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
  final _heroPageCtrl = PageController(viewportFraction: 0.91);

  @override
  void initState() {
    super.initState();
    final cubit = context.read<HomeCubit>();
    if (cubit.state.feed == null && !cubit.state.loading) {
      final lang = context.read<SettingsCubit>().state.locale.languageCode;
      cubit.load(lang);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _heroPageCtrl.dispose();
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
            const KoryanaLogo(size: 34),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.appName),
                Text(
                  '🇸🇦 ${settings.currency}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryEmerald,
                  ),
                ),
              ],
            ),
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
            tooltip: l10n.notifications,
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () => context.push('/notifications'),
          ),
          IconButton(
            tooltip: l10n.chatSupport,
            icon: const Icon(Icons.support_agent_rounded),
            onPressed: () => context.push('/conversations'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<HomeCubit>().load(settings.locale.languageCode),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 104),
          children: [
            // Premium Saudi Automotive Hero Search Header
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppTheme.navy, Color(0xFF102A5E)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppTheme.primaryEmerald.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryEmerald.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          l10n.isAr
                              ? '10,000 وون كوري ≈ ${(settings.publicConfig.krwToSarRate * 10000).toStringAsFixed(1)} ر.س'
                              : '10,000 KRW ≈ ${(settings.publicConfig.krwToSarRate * 10000).toStringAsFixed(1)} SAR',
                          style: const TextStyle(
                            color: Color(0xFF00D2A0),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => context.push('/showroom'),
                        icon: const Icon(Icons.storefront_rounded, size: 16),
                        label: Text(
                          l10n.isAr ? 'المعرض المحلي' : 'Showroom',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.isAr
                        ? 'استورد سيارتك الكورية إلى السعودية بثقة كاملة'
                        : 'Import Your Korean Vehicle to Saudi Arabia',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.tagline,
                    style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _searchCtrl,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (v) =>
                        context.go('/cars?q=${Uri.encodeComponent(v.trim())}'),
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
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: CarListSkeleton(count: 3),
                  );
                }
                if (state.failure != null) {
                  if (state.failure!.isApiKeyMissing) {
                    return ApiNotConfiguredCard(
                      customNotice: state.failure!.message,
                      onRetry: () =>
                          context.read<HomeCubit>().load(settings.locale.languageCode),
                    );
                  }
                  return EmptyStateView(
                    icon: Icons.cloud_off_rounded,
                    title: state.failure!.message,
                    actionLabel: l10n.retry,
                    onAction: () =>
                        context.read<HomeCubit>().load(settings.locale.languageCode),
                  );
                }

                final feed = state.feed;
                if (feed == null) return const SizedBox.shrink();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Hero Cars Carousel
                    if (feed.heroCars.isNotEmpty) ...[
                      _sectionHeader(l10n.heroCars, null),
                      SizedBox(
                        height: 205,
                        child: PageView.builder(
                          controller: _heroPageCtrl,
                          itemCount: feed.heroCars.length,
                          itemBuilder: (_, idx) {
                            final hero = feed.heroCars[idx];
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: GestureDetector(
                                onTap: () => context.push('/car/${hero.id}'),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(22),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      if (hero.thumbnailUrl != null)
                                        CachedNetworkImage(
                                          imageUrl: hero.thumbnailUrl!,
                                          fit: BoxFit.cover,
                                          memCacheWidth: 960,
                                        ),
                                      Container(
                                        decoration: const BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [Colors.transparent, Colors.black87],
                                          ),
                                        ),
                                      ),
                                      PositionedDirectional(
                                        bottom: 14,
                                        start: 16,
                                        end: 16,
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    hero.localizedTitle(l10n.isAr),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontWeight: FontWeight.w900,
                                                      fontSize: 16,
                                                    ),
                                                  ),
                                                  Text(
                                                    '${hero.year ?? ''} • ${PriceFormatter.formatMileage(hero.mileageKm, isAr: l10n.isAr)}',
                                                    style: const TextStyle(
                                                      color: Colors.white70,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 6,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppTheme.primaryEmerald,
                                                borderRadius: BorderRadius.circular(14),
                                              ),
                                              child: Text(
                                                PriceFormatter.formatPrimary(
                                                  currency: settings.currency,
                                                  isAr: l10n.isAr,
                                                  sar: hero.priceSar,
                                                  krw: hero.priceKrw,
                                                ),
                                                style: const TextStyle(
                                                  color: AppTheme.navy,
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],

                    // Brands horizontal chips
                    if (feed.brands.isNotEmpty) ...[
                      _sectionHeader(l10n.browseByBrand, null),
                      SizedBox(
                        height: 44,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: feed.brands.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, i) {
                            final b = feed.brands[i];
                            return ActionChip(
                              label: Text(
                                l10n.isAr ? b.displayNameAr : b.name,
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                              onPressed: () =>
                                  context.go('/cars?brand=${Uri.encodeComponent(b.name)}'),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],

                    // Clearly Separated Local Saudi Showroom Section
                    if (feed.localShowroom.isNotEmpty) ...[
                      _sectionHeader(
                        l10n.localShowroom,
                        () => context.push('/showroom'),
                      ),
                      SizedBox(
                        height: 368,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: feed.localShowroom.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 12),
                          itemBuilder: (_, i) {
                            final item = feed.localShowroom[i];
                            final summary = item.toCarSummary();
                            return CarCard(
                              width: 272,
                              car: summary,
                              currency: 'SAR',
                              isFavorite: favState.isFavorite(summary.id),
                              onTap: () => context.push('/showroom'),
                              onFavoriteTap: () => _toggleFav(context, summary),
                            );
                          },
                        ),
                      ),
                    ],

                    if (!feed.isProviderConfigured || feed.providerErrorCode != null)
                      ApiNotConfiguredCard(
                        customNotice: feed.providerNotice,
                        onRetry: () =>
                            context.read<HomeCubit>().load(settings.locale.languageCode),
                      )
                    else ...[
                      if (feed.featured.isNotEmpty)
                        _horizontalSection(
                          context,
                          l10n.featuredCars,
                          feed.featured,
                          settings.currency,
                          favState,
                          compareState,
                        ),
                      if (feed.specialOffers.isNotEmpty)
                        _horizontalSection(
                          context,
                          l10n.specialOffers,
                          feed.specialOffers,
                          settings.currency,
                          favState,
                          compareState,
                        ),
                      if (feed.recommended.isNotEmpty)
                        _horizontalSection(
                          context,
                          l10n.recommendedCars,
                          feed.recommended,
                          settings.currency,
                          favState,
                          compareState,
                        ),
                      if (feed.mostViewed.isNotEmpty)
                        _horizontalSection(
                          context,
                          l10n.mostViewed,
                          feed.mostViewed,
                          settings.currency,
                          favState,
                          compareState,
                        ),
                      if (feed.latest.isNotEmpty) ...[
                        _sectionHeader(l10n.latestCars, () => context.go('/cars')),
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
                                  onCompareTap: () =>
                                      context.read<CompareCubit>().toggle(car),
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
          height: 374,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: cars.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final car = cars[i];
              return CarCard(
                width: 272,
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
        const SizedBox(height: 6),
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
            TextButton(
              onPressed: onSeeAll,
              child: Text(l10n.isAr ? 'عرض الكل' : 'See all'),
            ),
        ],
      ),
    );
  }

  void _toggleFav(BuildContext context, CarSummary car) {
    final l10n = AppL10n.of(context);
    final wasFav = context.read<FavoritesCubit>().state.isFavorite(car.id);
    context.read<FavoritesCubit>().toggle(car);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text(
          wasFav
              ? (l10n.isAr ? 'تمت الإزالة من المفضلة' : 'Removed from Favorites')
              : (l10n.isAr ? 'تم الحفظ في المفضلة (متاحة بدون إنترنت)' : 'Saved to offline Favorites'),
        ),
      ),
    );
  }
}
