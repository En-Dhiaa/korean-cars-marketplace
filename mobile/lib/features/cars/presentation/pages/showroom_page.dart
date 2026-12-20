import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/price_formatter.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../requests/presentation/cubit/requests_cubit.dart';
import '../../data/cars_repository.dart';
import '../../domain/entities/car_entity.dart';

class ShowroomPage extends StatefulWidget {
  const ShowroomPage({super.key});

  @override
  State<ShowroomPage> createState() => _ShowroomPageState();
}

class _ShowroomPageState extends State<ShowroomPage> {
  String _condition = '';
  List<ShowroomCarItem> _cars = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await sl<CarsRepository>().getLocalShowroomCars();
    if (mounted) {
      setState(() {
        _cars = list;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final isAr = l10n.isAr;
    final filtered = _condition.isEmpty
        ? _cars
        : _cars.where((c) => c.condition == _condition).toList();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.localShowroom)),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _chip('', isAr ? 'الكل' : 'All'),
                  const SizedBox(width: 8),
                  _chip('zero_km', isAr ? 'أصفار (0 كم)' : 'Zero KM'),
                  const SizedBox(width: 8),
                  _chip('new', isAr ? 'جديدة' : 'New'),
                  const SizedBox(width: 8),
                  _chip('used', isAr ? 'مستعملة' : 'Used'),
                ],
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Padding(padding: EdgeInsets.all(16), child: CarListSkeleton(count: 3))
                : filtered.isEmpty
                    ? EmptyStateView(
                        icon: Icons.storefront_outlined,
                        title: isAr
                            ? 'لا توجد سيارات معروضة حالياً في المعرض المحلي'
                            : 'No local showroom vehicles available right now',
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 14),
                          itemBuilder: (_, idx) {
                            final c = filtered[idx];
                            return Card(
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AspectRatio(
                                    aspectRatio: 16 / 10,
                                    child: c.photos.isNotEmpty
                                        ? CachedNetworkImage(
                                            imageUrl: c.photos.first,
                                            fit: BoxFit.cover,
                                          )
                                        : Container(
                                            color: AppTheme.midnightSurface,
                                            child: const Icon(
                                              Icons.storefront_rounded,
                                              size: 56,
                                              color: Colors.white54,
                                            ),
                                          ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppTheme.primaryEmerald,
                                                borderRadius: BorderRadius.circular(14),
                                              ),
                                              child: Text(
                                                '🇸🇦 ${isAr ? c.cityAr : c.cityEn}',
                                                style: const TextStyle(
                                                  color: AppTheme.navy,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Chip(
                                              visualDensity: VisualDensity.compact,
                                              label: Text(
                                                c.condition.toUpperCase(),
                                                style: const TextStyle(fontSize: 11),
                                              ),
                                            ),
                                            const Spacer(),
                                            Text(
                                              '${c.year}',
                                              style: const TextStyle(fontWeight: FontWeight.w800),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          isAr ? c.titleAr : c.titleEn,
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${PriceFormatter.formatMileage(c.mileageKm, isAr: isAr)} • ${c.fuelType} • ${c.transmission}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade500,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              PriceFormatter.formatSar(c.priceSar, isAr: isAr),
                                              style: TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.w900,
                                                color: Theme.of(context).colorScheme.primary,
                                              ),
                                            ),
                                            Row(
                                              children: [
                                                if (c.whatsAppUrl != null)
                                                  IconButton.filled(
                                                    style: IconButton.styleFrom(
                                                      backgroundColor: const Color(0xFF16A34A),
                                                    ),
                                                    icon: const Icon(
                                                      Icons.chat_rounded,
                                                      color: Colors.white,
                                                    ),
                                                    onPressed: () => launchUrl(
                                                      Uri.parse(c.whatsAppUrl!),
                                                      mode: LaunchMode.externalApplication,
                                                    ),
                                                  ),
                                                const SizedBox(width: 8),
                                                ElevatedButton(
                                                  onPressed: () => _orderShowroomCar(c),
                                                  child: Text(isAr ? 'حجز / طلب' : 'Reserve'),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String val, String label) {
    return ChoiceChip(
      selected: _condition == val,
      label: Text(label),
      onSelected: (_) => setState(() => _condition = val),
    );
  }

  Future<void> _orderShowroomCar(ShowroomCarItem item) async {
    if (!context.read<AuthCubit>().state.isAuthenticated) {
      context.push('/login');
      return;
    }
    final isAr = AppL10n.of(context).isAr;
    final (order, err) = await context.read<RequestsCubit>().submit(
          car: item.toCarSummary(),
          city: item.cityAr,
          phone: context.read<AuthCubit>().state.user?.phoneNumber,
          note: isAr ? 'طلب حجز من المعرض السعودي المحلي' : 'Local Saudi Showroom reservation',
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            order != null
                ? (isAr ? 'تم تسجيل طلب الحجز بنجاح!' : 'Showroom reservation submitted!')
                : (err ?? 'Failed'),
          ),
        ),
      );
    }
  }
}
