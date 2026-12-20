import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../data/cars_repository.dart';
import '../../domain/entities/car_entity.dart';
import '../cubit/cars_cubits.dart';

class SavedSearchesPage extends StatefulWidget {
  const SavedSearchesPage({super.key});

  @override
  State<SavedSearchesPage> createState() => _SavedSearchesPageState();
}

class _SavedSearchesPageState extends State<SavedSearchesPage> {
  List<SavedSearchItem> _items = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await sl<CarsRepository>().getSavedSearches();
    if (mounted) {
      setState(() {
        _items = list;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final auth = context.watch<AuthCubit>().state;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.savedSearches)),
      body: !auth.isAuthenticated
          ? EmptyStateView(
              icon: Icons.saved_search_rounded,
              title: l10n.loginRequired,
              actionLabel: l10n.login,
              onAction: () => context.push('/login'),
            )
          : _loading
              ? const Center(child: CircularProgressIndicator())
              : _items.isEmpty
                  ? EmptyStateView(
                      icon: Icons.notifications_none_rounded,
                      title: l10n.isAr
                          ? 'لا توجد عمليات بحث محفوظة بعد'
                          : 'No saved searches yet',
                      subtitle: l10n.isAr
                          ? 'اختر فلاتر البحث في صفحة استكشف واضغط "حفظ البحث وتفعيل التنبيه".'
                          : 'Apply filters on Explore and tap "Save Search & Alert".',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, idx) {
                        final item = _items[idx];
                        return Card(
                          child: ListTile(
                            leading: Icon(
                              item.notifyPush
                                  ? Icons.notifications_active_rounded
                                  : Icons.notifications_off_outlined,
                            ),
                            title: Text(
                              item.title,
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            subtitle: Text(
                              [
                                if (item.manufacturer != null) item.manufacturer!,
                                if (item.model != null) item.model!,
                                if (item.yearFrom != null || item.yearTo != null)
                                  '${item.yearFrom ?? '*'}–${item.yearTo ?? '*'}',
                                if (item.minPriceSar != null || item.maxPriceSar != null)
                                  '${item.minPriceSar?.round() ?? 0}–${item.maxPriceSar?.round() ?? '∞'} SAR',
                              ].join(' • '),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                              onPressed: () async {
                                await sl<CarsRepository>().deleteSavedSearch(item.id);
                                _load();
                              },
                            ),
                            onTap: () {
                              final lang =
                                  context.read<SettingsCubit>().state.locale.languageCode;
                              context.read<CarsListCubit>().search(
                                    CarFilter(
                                      manufacturer: item.manufacturer,
                                      model: item.model,
                                      yearFrom: item.yearFrom,
                                      yearTo: item.yearTo,
                                      priceFromSar: item.minPriceSar,
                                      priceToSar: item.maxPriceSar,
                                    ),
                                    lang: lang,
                                  );
                              context.go('/cars');
                            },
                          ),
                        );
                      },
                    ),
    );
  }
}
