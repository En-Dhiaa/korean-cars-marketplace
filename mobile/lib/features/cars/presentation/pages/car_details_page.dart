import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/price_formatter.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../chat/presentation/cubit/chat_cubit.dart';
import '../../../compare/presentation/cubit/compare_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../../requests/presentation/cubit/requests_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../domain/entities/car_entity.dart';
import '../cubit/cars_cubits.dart';

class CarDetailsPage extends StatefulWidget {
  final String carId;
  const CarDetailsPage({super.key, required this.carId});

  @override
  State<CarDetailsPage> createState() => _CarDetailsPageState();
}

class _CarDetailsPageState extends State<CarDetailsPage> {
  int _photoIndex = 0;
  String? _overrideBodyCategory;

  static const _saudiCitiesAr = [
    'الرياض',
    'جدة',
    'الدمام',
    'مكة المكرمة',
    'المدينة المنورة',
    'الخبر',
    'أبها',
    'تبوك',
    'القصيم',
  ];

  @override
  void initState() {
    super.initState();
    final lang = context.read<SettingsCubit>().state.locale.languageCode;
    context.read<CarDetailsCubit>().load(widget.carId, lang: lang);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final isAr = l10n.isAr;
    final settings = context.watch<SettingsCubit>().state;
    final favState = context.watch<FavoritesCubit>().state;
    final compareState = context.watch<CompareCubit>().state;

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'تفاصيل السيارة' : 'Vehicle Details'),
      ),
      body: BlocBuilder<CarDetailsCubit, CarDetailsState>(
        builder: (context, state) {
          if (state.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.failure != null) {
            if (state.failure!.isSoldOrRemoved) {
              return EmptyStateView(
                icon: Icons.do_not_disturb_alt_rounded,
                title: l10n.soldOrRemoved,
              );
            }
            if (state.failure!.isApiKeyMissing) {
              return ApiNotConfiguredCard(customNotice: state.failure!.message);
            }
            return EmptyStateView(
              icon: Icons.error_outline_rounded,
              title: state.failure!.message,
              actionLabel: l10n.retry,
              onAction: () => context
                  .read<CarDetailsCubit>()
                  .load(widget.carId, lang: settings.locale.languageCode),
            );
          }

          final car = state.car;
          if (car == null) return const SizedBox.shrink();

          final photos = car.photos.isNotEmpty
              ? car.photos
              : (car.thumbnailUrl != null ? [car.thumbnailUrl!] : <String>[]);
          final isFav = favState.isFavorite(car.id) || car.isFavorite;

          final cfg = settings.publicConfig;
          final importBreakdown = (_overrideBodyCategory != null || car.importCost == null)
              ? SaudiImportBreakdown.calculateLocal(
                  priceKrw: car.priceKrw,
                  explicitSar: car.priceSar,
                  bodyType: _overrideBodyCategory ?? car.bodyType,
                  krwToSarRate: cfg.krwToSarRate,
                  updatedAt: cfg.exchangeRateUpdatedAt,
                  shippingSedanSar: cfg.shippingSedanSar,
                  shippingSuvSar: cfg.shippingSuvSar,
                  customsPercent: cfg.customsDutyPercent,
                  vatPercent: cfg.vatPercent,
                  clearanceSar: cfg.clearanceFeeSar,
                  additionalSar: cfg.additionalFeesSar,
                  serviceMarginEnabled: cfg.serviceMarginEnabled,
                  serviceFixedSar: cfg.serviceFeeFixedSar,
                )
              : car.importCost!;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    // HD Photo Gallery with Pinch-to-Zoom
                    AspectRatio(
                      aspectRatio: 16 / 10,
                      child: photos.isEmpty
                          ? Container(
                              color: AppTheme.midnightSurface,
                              child: const Icon(
                                Icons.directions_car_rounded,
                                size: 64,
                                color: Colors.white54,
                              ),
                            )
                          : Stack(
                              children: [
                                PageView.builder(
                                  itemCount: photos.length,
                                  onPageChanged: (i) => setState(() => _photoIndex = i),
                                  itemBuilder: (_, i) => GestureDetector(
                                    onTap: () => _openGallery(context, photos, i),
                                    child: CachedNetworkImage(
                                      imageUrl: photos[i],
                                      fit: BoxFit.cover,
                                      memCacheWidth: 1200,
                                      maxWidthDiskCache: 1600,
                                    ),
                                  ),
                                ),
                                PositionedDirectional(
                                  bottom: 10,
                                  end: 12,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Text(
                                      '${_photoIndex + 1} / ${photos.length}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),

                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (car.isStale)
                            Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.amber.shade50,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                isAr
                                    ? 'بيانات مخزنة مؤقتاً — تعذر التحديث اللحظي من المصدر.'
                                    : 'Cached listing — live upstream refresh temporarily unavailable.',
                                style: const TextStyle(fontSize: 12, color: Color(0xFF92400E)),
                              ),
                            ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      car.localizedTitle(isAr),
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${l10n.listingId}: #${car.id} • ${car.listingStatus}',
                                      style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: l10n.shareCar,
                                icon: const Icon(Icons.share_outlined),
                                onPressed: () {
                                  final shareText =
                                      '${car.localizedTitle(isAr)}\n'
                                      '${PriceFormatter.formatSar(car.priceSar, isAr: isAr)}\n'
                                      '${car.listingUrl ?? ""}';
                                  SharePlus.instance.share(ShareParams(text: shareText.trim()));
                                },
                              ),
                              IconButton(
                                icon: Icon(
                                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                  color: isFav ? const Color(0xFFE11D48) : null,
                                ),
                                onPressed: () {
                                  if (!context.read<AuthCubit>().state.isAuthenticated) {
                                    context.push('/login');
                                    return;
                                  }
                                  HapticFeedback.lightImpact();
                                  context.read<FavoritesCubit>().toggle(car);
                                },
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.compare_arrows_rounded,
                                  color: compareState.contains(car.id)
                                      ? Theme.of(context).colorScheme.primary
                                      : null,
                                ),
                                onPressed: () {
                                  context.read<CompareCubit>().toggle(car);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isAr ? 'تم تحديث قائمة المقارنة' : 'Comparison list updated',
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Primary Saudi SAR Price + Original KRW + Exchange Rate Timestamp
                          Text(
                            PriceFormatter.formatPrimary(
                              currency: settings.currency,
                              isAr: isAr,
                              sar: car.priceSar,
                              krw: car.priceKrw,
                              usd: car.priceUsd,
                              eur: car.priceEur,
                              krwToSarRate: car.exchangeRateKrwToSar,
                            ),
                            style: TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w900,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${PriceFormatter.formatKrw(car.priceKrw)} • '
                            '1 KRW = ${car.exchangeRateKrwToSar.toStringAsFixed(6)} SAR '
                            '(${car.exchangeRateUpdatedAt.split('T').first})',
                            style: TextStyle(fontSize: 11.5, color: Colors.grey.shade500),
                          ),
                          const SizedBox(height: 18),

                          // Saudi Import Cost Calculator Card
                          if (importBreakdown.vehiclePriceSar > 0) ...[
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            l10n.importCalculatorTitle,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                        SegmentedButton<String>(
                                          segments: [
                                            ButtonSegment(
                                              value: 'Sedan',
                                              label: Text(isAr ? 'سيدان' : 'Sedan'),
                                            ),
                                            ButtonSegment(
                                              value: 'SUV',
                                              label: const Text('SUV'),
                                            ),
                                          ],
                                          selected: {
                                            (_overrideBodyCategory ??
                                                        (car.bodyType?.toUpperCase().contains('SUV') ==
                                                                true
                                                            ? 'SUV'
                                                            : 'Sedan')) ==
                                                    'SUV'
                                                ? 'SUV'
                                                : 'Sedan',
                                          },
                                          onSelectionChanged: (sel) {
                                            setState(() => _overrideBodyCategory = sel.first);
                                          },
                                        ),
                                      ],
                                    ),
                                    const Divider(height: 20),
                                    _calcRow(
                                      isAr ? 'سعر السيارة في كوريا' : 'Vehicle Price in Korea',
                                      PriceFormatter.formatSar(
                                        importBreakdown.vehiclePriceSar,
                                        isAr: isAr,
                                      ),
                                    ),
                                    _calcRow(
                                      isAr
                                          ? 'الشحن البحري إلى موانئ السعودية'
                                          : 'Sea Freight to Saudi Port',
                                      PriceFormatter.formatSar(
                                        importBreakdown.shippingFeeSar,
                                        isAr: isAr,
                                      ),
                                    ),
                                    _calcRow(
                                      isAr
                                          ? 'الرسوم الجمركية (${importBreakdown.customsDutyPercent.toStringAsFixed(0)}%)'
                                          : 'Customs Duty (${importBreakdown.customsDutyPercent.toStringAsFixed(0)}%)',
                                      PriceFormatter.formatSar(
                                        importBreakdown.customsDutySar,
                                        isAr: isAr,
                                      ),
                                    ),
                                    _calcRow(
                                      isAr
                                          ? 'ضريبة القيمة المضافة السعودية (${importBreakdown.vatPercent.toStringAsFixed(0)}%)'
                                          : 'Saudi VAT (${importBreakdown.vatPercent.toStringAsFixed(0)}%)',
                                      PriceFormatter.formatSar(
                                        importBreakdown.vatSar,
                                        isAr: isAr,
                                      ),
                                    ),
                                    _calcRow(
                                      isAr ? 'التخليص الجمركي والميناء' : 'Customs Clearance',
                                      PriceFormatter.formatSar(
                                        importBreakdown.clearanceFeeSar,
                                        isAr: isAr,
                                      ),
                                    ),
                                    _calcRow(
                                      isAr ? 'مطابقة SASO والفحص والمناولة' : 'SASO & Inspection',
                                      PriceFormatter.formatSar(
                                        importBreakdown.additionalFeesSar,
                                        isAr: isAr,
                                      ),
                                    ),
                                    if (importBreakdown.serviceMarginApplied)
                                      _calcRow(
                                        isAr ? 'عمولة خدمة كوريانا' : 'Koryana Service Fee',
                                        PriceFormatter.formatSar(
                                          importBreakdown.serviceMarginSar,
                                          isAr: isAr,
                                        ),
                                      ),
                                    const Divider(height: 18),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          isAr
                                              ? 'الإجمالي التقديري واصل السعودية'
                                              : 'Estimated Total Landed (SA)',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                        Text(
                                          PriceFormatter.formatSar(
                                            importBreakdown.totalEstimatedLandedSar,
                                            isAr: isAr,
                                          ),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 18,
                                            color: AppTheme.primaryEmerald,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      isAr
                                          ? importBreakdown.disclaimerAr
                                          : importBreakdown.disclaimerEn,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade500,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                          ],

                          // Verified Vehicle Specifications (strictly non-null source fields only!)
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              if (car.year != null) _specTile(l10n.year, '${car.year}'),
                              if (car.registrationMonth != null)
                                _specTile(l10n.firstRegistration, car.registrationMonth!),
                              if (car.mileageKm != null)
                                _specTile(
                                  l10n.mileage,
                                  PriceFormatter.formatMileage(car.mileageKm, isAr: isAr),
                                ),
                              if (car.localizedFuel(isAr) != null)
                                _specTile(l10n.fuel, car.localizedFuel(isAr)!),
                              if (car.localizedTransmission(isAr) != null)
                                _specTile(l10n.transmission, car.localizedTransmission(isAr)!),
                              if (car.engineCc != null) _specTile(l10n.engine, '${car.engineCc} cc'),
                              if (car.powerPs != null) _specTile('Power', '${car.powerPs} PS'),
                              if (car.localizedColor(isAr) != null)
                                _specTile(l10n.color, car.localizedColor(isAr)!),
                              if (car.localizedInteriorColor(isAr) != null)
                                _specTile(l10n.interiorColor, car.localizedInteriorColor(isAr)!),
                              if (car.drivetrain != null)
                                _specTile(l10n.drivetrain, car.drivetrain!),
                              if (car.localizedBody(isAr) != null)
                                _specTile(l10n.bodyType, car.localizedBody(isAr)!),
                              if (car.seats != null) _specTile(l10n.seats, '${car.seats}'),
                              if (car.vin != null && car.vin!.isNotEmpty)
                                _specTile('VIN / الشاصي', car.vin!),
                              if (car.region != null) _specTile(l10n.region, car.region!),
                              if (car.badge != null)
                                _specTile(isAr ? 'الفئة' : 'Trim', car.badge!),
                            ],
                          ),

                          if (car.inspection != null) ...[
                            const SizedBox(height: 20),
                            Text(
                              l10n.inspectionReport,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 8),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (car.inspection!.accidentFree != null)
                                      Text(
                                        car.inspection!.accidentFree!
                                            ? (isAr
                                                ? '✓ خالية من الحوادث الهيكلية حسب تقرير ENCAR'
                                                : '✓ Accident-free per ENCAR inspection')
                                            : (isAr
                                                ? '⚠ توجد سجلات حوادث في التقرير الكوري'
                                                : '⚠ Accident records reported in Korea'),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: car.inspection!.accidentFree!
                                              ? AppTheme.primaryEmerald
                                              : Colors.orangeAccent,
                                        ),
                                      ),
                                    if (car.inspection!.simpleRepair != null)
                                      Text(
                                        '${isAr ? "إصلاح سطحي بسيط:" : "Simple panel repair:"} '
                                        '${car.inspection!.simpleRepair! ? (isAr ? "نعم" : "Yes") : (isAr ? "لا" : "No")}',
                                      ),
                                    if (car.inspection!.accidentsCount != null)
                                      Text(
                                        '${isAr ? "إجمالي مطالبات التأمين:" : "Insurance accident claims:"} '
                                        '${car.inspection!.accidentsCount}',
                                      ),
                                    if (car.inspection!.ownDamageCostKrw != null &&
                                        car.inspection!.ownDamageCostKrw! > 0)
                                      Text(
                                        '${isAr ? "تكلفة إصلاح التأمين:" : "Own damage cost:"} '
                                        '${PriceFormatter.formatKrw(car.inspection!.ownDamageCostKrw)}',
                                      ),
                                    if (car.inspection!.ownerChanges != null)
                                      Text(
                                        '${isAr ? "عدد تغييرات المالك في كوريا:" : "Owner changes in Korea:"} '
                                        '${car.inspection!.ownerChanges}',
                                      ),
                                    if (car.inspection!.firstRegistrationDate != null)
                                      Text(
                                        '${isAr ? "أول تسجيل في كوريا:" : "First Korean registration:"} '
                                        '${car.inspection!.firstRegistrationDate}',
                                      ),
                                    if (car.inspection!.summary != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(car.inspection!.summary!),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],

                          if (car.options.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            Text(
                              isAr ? 'التجهيزات والمواصفات الإضافية' : 'Vehicle Options',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: car.options
                                  .map((o) => Chip(label: Text(o, style: const TextStyle(fontSize: 12))))
                                  .toList(),
                            ),
                          ],

                          if (car.listingUrl != null && car.listingUrl!.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            TextButton.icon(
                              icon: const Icon(Icons.open_in_new_rounded),
                              label: Text(l10n.viewOriginal),
                              onPressed: () => launchUrl(
                                Uri.parse(car.listingUrl!),
                                mode: LaunchMode.externalApplication,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Bottom Action Bar: Request Saudi Import / Dynamic WhatsApp / Realtime Chat
              SafeArea(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    border: Border(
                      top: BorderSide(color: Colors.grey.withValues(alpha: 0.25)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: () => _openRequestDialog(context, car),
                          icon: const Icon(Icons.local_shipping_outlined, size: 18),
                          label: Text(
                            l10n.requestCar,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          foregroundColor: Colors.white,
                        ),
                        tooltip: l10n.whatsapp,
                        icon: const Icon(Icons.chat_rounded),
                        onPressed: () => _openWhatsApp(context, car),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filledTonal(
                        tooltip: l10n.chatSupport,
                        icon: const Icon(Icons.support_agent_rounded),
                        onPressed: () => _openInternalChat(context, car),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _calcRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12.5)),
          Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _specTile(String label, String value) {
    return Container(
      width: (MediaQuery.of(context).size.width - 42) / 2,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  void _openGallery(BuildContext context, List<String> photos, int initialIndex) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
          body: PhotoViewGallery.builder(
            pageController: PageController(initialPage: initialIndex),
            itemCount: photos.length,
            builder: (_, i) => PhotoViewGalleryPageOptions(
              imageProvider: CachedNetworkImageProvider(photos[i]),
              minScale: PhotoViewComputedScale.contained,
              maxScale: PhotoViewComputedScale.covered * 3,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openWhatsApp(BuildContext context, CarDetail car) async {
    final l10n = AppL10n.of(context);
    final url = car.whatsAppUrl;
    if (url == null || url.isEmpty) {
      if (car.whatsAppMessage != null && car.whatsAppMessage!.isNotEmpty) {
        await Clipboard.setData(ClipboardData(text: car.whatsAppMessage!));
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.isAr
                  ? 'تم نسخ رسالة الاستفسار المجهزة إلى الحافظة.'
                  : 'Inquiry text copied to clipboard.',
            ),
          ),
        );
      }
      return;
    }
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Future<void> _openInternalChat(BuildContext context, CarDetail car) async {
    if (!context.read<AuthCubit>().state.isAuthenticated) {
      context.push('/login');
      return;
    }
    final conv = await context.read<ChatCubit>().createOrOpenForCar(
          externalCarId: car.id,
          carTitle: car.title,
        );
    if (conv != null && context.mounted) {
      context.push('/chat/${conv.id}?title=${Uri.encodeComponent(car.title)}');
    }
  }

  Future<void> _openRequestDialog(BuildContext context, CarDetail car) async {
    if (!context.read<AuthCubit>().state.isAuthenticated) {
      context.push('/login');
      return;
    }
    final l10n = AppL10n.of(context);
    String selectedCity = _saudiCitiesAr.first;
    final phoneCtrl = TextEditingController(
      text: context.read<AuthCubit>().state.user?.phoneNumber ?? '',
    );
    final noteCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: Text(l10n.requestCar),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedCity,
                  decoration: InputDecoration(
                    labelText: l10n.isAr
                        ? 'مدينة التسليم في المملكة العربية السعودية 🇸🇦'
                        : 'Delivery City in Saudi Arabia 🇸🇦',
                  ),
                  items: _saudiCitiesAr
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setModal(() => selectedCity = v ?? _saudiCitiesAr.first),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: l10n.phone),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: l10n.isAr ? 'ملاحظات إضافية' : 'Additional Notes',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.shareOrSend),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      final (order, err) = await context.read<RequestsCubit>().submit(
            car: car,
            city: selectedCity,
            phone: phoneCtrl.text.trim(),
            note: noteCtrl.text.trim(),
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              order != null
                  ? (l10n.isAr
                      ? 'تم تسجيل طلب الاستيراد إلى $selectedCity بنجاح!'
                      : 'Saudi import order submitted successfully!')
                  : (err ?? 'Failed'),
            ),
          ),
        );
      }
    }
  }
}
