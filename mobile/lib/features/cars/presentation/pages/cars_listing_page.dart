import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/widgets/car_card.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../compare/presentation/cubit/compare_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../data/cars_repository.dart';
import '../../domain/entities/car_entity.dart';
import '../cubit/cars_cubits.dart';
import 'filters_sheet.dart';

class CarsListingPage extends StatefulWidget {
  final String? initialQuery;
  final String? initialBrand;
  const CarsListingPage({super.key, this.initialQuery, this.initialBrand});

  @override
  State<CarsListingPage> createState() => _CarsListingPageState();
}

class _CarsListingPageState extends State<CarsListingPage> {
  final _scrollCtrl = ScrollController();
  late final TextEditingController _searchCtrl =
      TextEditingController(text: widget.initialQuery ?? '');
  List<String> _history = const [];

  @override
  void initState() {
    super.initState();
    final cubit = context.read<CarsListCubit>();
    final hasParams =
        (widget.initialQuery?.isNotEmpty == true) || (widget.initialBrand?.isNotEmpty == true);
    if (hasParams || cubit.state.cars.isEmpty) {
      final lang = context.read<SettingsCubit>().state.locale.languageCode;
      cubit.search(
        CarFilter(q: widget.initialQuery, manufacturer: widget.initialBrand),
        lang: lang,
      );
    }
    _scrollCtrl.addListener(_onScroll);
    _loadHistory();
  }

  @override
  void didUpdateWidget(covariant CarsListingPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialQuery != widget.initialQuery ||
        oldWidget.initialBrand != widget.initialBrand) {
      _searchCtrl.text = widget.initialQuery ?? '';
      final lang = context.read<SettingsCubit>().state.locale.languageCode;
      context.read<CarsListCubit>().search(
            CarFilter(q: widget.initialQuery, manufacturer: widget.initialBrand),
            lang: lang,
          );
    }
  }

  Future<void> _loadHistory() async {
    final h = await sl<CarsRepository>().getSearchHistory();
    if (mounted) setState(() => _history = h);
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >= _scrollCtrl.position.maxScrollExtent - 300) {
      final lang = context.read<SettingsCubit>().state.locale.languageCode;
      context.read<CarsListCubit>().loadMore(lang: lang);
    }
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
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
        title: Text(l10n.navCars),
        actions: [
          IconButton(
            tooltip: l10n.savedSearches,
            icon: const Icon(Icons.saved_search_rounded),
            onPressed: () => context.push('/saved-searches'),
          ),
          if (compareState.cars.isNotEmpty)
            IconButton(
              icon: Badge(
                label: Text('${compareState.cars.length}'),
                child: const Icon(Icons.compare_arrows_rounded),
              ),
              onPressed: () => context.push('/compare'),
            ),
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            onPressed: () async {
              final cubit = context.read<CarsListCubit>();
              final current = cubit.state.filter;
              final next = await showModalBottomSheet<CarFilter>(
                context: context,
                isScrollControlled: true,
                builder: (_) => FiltersSheet(initial: current),
              );
              if (next != null && mounted) {
                cubit.search(next, lang: settings.locale.languageCode);
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              onSubmitted: (v) {
                final cur = context.read<CarsListCubit>().state.filter;
                context
                    .read<CarsListCubit>()
                    .search(cur.copyWith(q: v.trim()), lang: settings.locale.languageCode);
              },
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear_rounded),
                  onPressed: () {
                    _searchCtrl.clear();
                    context
                        .read<CarsListCubit>()
                        .search(const CarFilter(), lang: settings.locale.languageCode);
                  },
                ),
              ),
            ),
          ),
          // Active Selected Filter Chips + Save Search & Smart Alert Button
          BlocBuilder<CarsListCubit, CarsListState>(
            builder: (context, state) {
              final f = state.filter;
              final chips = <String>[
                if (f.manufacturer != null) f.manufacturer!,
                if (f.model != null) f.model!,
                if (f.yearFrom != null || f.yearTo != null)
                  '${f.yearFrom ?? '*'}–${f.yearTo ?? '*'}',
                if (f.priceFromSar != null || f.priceToSar != null)
                  '${f.priceFromSar?.round() ?? 0}–${f.priceToSar?.round() ?? '∞'} SAR',
                if (f.fuel != null) f.fuel!,
                if (f.bodyType != null) f.bodyType!,
                if (f.color != null) f.color!,
                if (f.interiorColor != null) 'Int: ${f.interiorColor}',
              ];
              if (chips.isEmpty && (f.q == null || f.q!.isEmpty)) {
                return const SizedBox.shrink();
              }
              return SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.notifications_active_outlined, size: 16),
                      label: Text(
                        l10n.saveSearch,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      onPressed: () => _promptSaveSearch(context, f),
                    ),
                    const SizedBox(width: 8),
                    ...chips.map(
                      (label) => Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(label, style: const TextStyle(fontSize: 11.5)),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        _searchCtrl.clear();
                        context
                            .read<CarsListCubit>()
                            .search(const CarFilter(), lang: settings.locale.languageCode);
                      },
                      child: Text(l10n.reset),
                    ),
                  ],
                ),
              );
            },
          ),
          if (_history.isNotEmpty)
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  ..._history.map(
                    (h) => Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: ActionChip(
                        avatar: const Icon(Icons.history_rounded, size: 15),
                        label: Text(h, style: const TextStyle(fontSize: 12)),
                        onPressed: () {
                          _searchCtrl.text = h;
                          context
                              .read<CarsListCubit>()
                              .search(CarFilter(q: h), lang: settings.locale.languageCode);
                        },
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.reset,
                    icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                    onPressed: () async {
                      await sl<CarsRepository>().clearSearchHistory();
                      if (mounted) setState(() => _history = const []);
                    },
                  ),
                ],
              ),
            ),
          Expanded(
            child: BlocBuilder<CarsListCubit, CarsListState>(
              builder: (context, state) {
                if (state.loading) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: CarListSkeleton(count: 4),
                  );
                }
                if (state.failure != null) {
                  if (state.failure!.isApiKeyMissing) {
                    return SingleChildScrollView(
                      child: ApiNotConfiguredCard(
                        customNotice: state.failure!.message,
                        onRetry: () => context
                            .read<CarsListCubit>()
                            .search(state.filter, lang: settings.locale.languageCode),
                      ),
                    );
                  }
                  return EmptyStateView(
                    icon: Icons.error_outline_rounded,
                    title: state.failure!.message,
                    actionLabel: l10n.retry,
                    onAction: () => context
                        .read<CarsListCubit>()
                        .search(state.filter, lang: settings.locale.languageCode),
                  );
                }
                if (state.cars.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.search_off_rounded,
                    title: l10n.emptyCars,
                    actionLabel: l10n.reset,
                    onAction: () {
                      _searchCtrl.clear();
                      context
                          .read<CarsListCubit>()
                          .search(const CarFilter(), lang: settings.locale.languageCode);
                    },
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => context
                      .read<CarsListCubit>()
                      .search(state.filter, lang: settings.locale.languageCode),
                  child: ListView.separated(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
                    itemCount: state.cars.length + (state.loadingMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (_, i) {
                      if (i >= state.cars.length) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(12),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }
                      final car = state.cars[i];
                      return CarCard(
                        car: car,
                        currency: settings.currency,
                        isFavorite: favState.isFavorite(car.id),
                        isInCompare: compareState.contains(car.id),
                        onTap: () => context.push('/car/${car.id}'),
                        onFavoriteTap: () {
                          final wasFav = context.read<FavoritesCubit>().state.isFavorite(car.id);
                          context.read<FavoritesCubit>().toggle(car);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 2),
                              content: Text(
                                wasFav
                                    ? (l10n.isAr ? 'تمت الإزالة من المفضلة' : 'Removed from Favorites')
                                    : (l10n.isAr ? 'تم الحفظ في المفضلة على الهاتف (بدون إنترنت)' : 'Saved to offline Favorites'),
                              ),
                            ),
                          );
                        },
                        onCompareTap: () => context.read<CompareCubit>().toggle(car),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _promptSaveSearch(BuildContext context, CarFilter filter) async {
    final l10n = AppL10n.of(context);
    final defaultTitle = [
      filter.manufacturer,
      filter.model,
      filter.q,
    ].where((e) => e != null && e.isNotEmpty).join(' ');
    final titleCtrl = TextEditingController(
      text: defaultTitle.isEmpty ? (l10n.isAr ? 'بحث محفوظ' : 'Saved Search') : defaultTitle,
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.saveSearch),
        content: TextField(
          controller: titleCtrl,
          decoration: InputDecoration(
            labelText: l10n.isAr ? 'اسم التنبيه (مثال: سوناتا 2022-2025)' : 'Alert Name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.save),
          ),
        ],
      ),
    );

    if (ok == true && context.mounted) {
      final err = await sl<CarsRepository>().createSavedSearch(
        title: titleCtrl.text,
        filter: filter,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              err == null
                  ? (l10n.isAr
                      ? 'تم حفظ البحث وتفعيل التنبيهات الذكية!'
                      : 'Search saved with smart push alerts!')
                  : err.message,
            ),
          ),
        );
      }
    }
  }
}
