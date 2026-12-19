import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/l10n/app_localizations.dart';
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

  @override
  void initState() {
    super.initState();
    final lang = context.read<SettingsCubit>().state.locale.languageCode;
    context.read<CarDetailsCubit>().load(widget.carId, lang: lang);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final settings = context.watch<SettingsCubit>().state;
    final favState = context.watch<FavoritesCubit>().state;
    final compareState = context.watch<CompareCubit>().state;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.isAr ? 'تفاصيل السيارة' : 'Car Details'),
      ),
      body: BlocBuilder<CarDetailsCubit, CarDetailsState>(
        builder: (context, state) {
          if (state.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.failure != null) {
            if (state.failure!.isSoldOrRemoved) {
              return EmptyStateView(icon: Icons.do_not_disturb_alt_rounded, title: l10n.soldOrRemoved);
            }
            if (state.failure!.isApiKeyMissing) {
              return ApiNotConfiguredCard(customNotice: state.failure!.message);
            }
            return EmptyStateView(
              icon: Icons.error_outline_rounded,
              title: state.failure!.message,
              actionLabel: l10n.retry,
              onAction: () => context.read<CarDetailsCubit>().load(widget.carId, lang: settings.locale.languageCode),
            );
          }

          final car = state.car;
          if (car == null) return const SizedBox.shrink();

          final photos = car.photos.isNotEmpty
              ? car.photos
              : (car.thumbnailUrl != null ? [car.thumbnailUrl!] : <String>[]);
          final isFav = favState.isFavorite(car.id) || car.isFavorite;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    // Photo gallery with pinch-zoom preview on tap
                    AspectRatio(
                      aspectRatio: 16 / 10,
                      child: photos.isEmpty
                          ? Container(color: Colors.grey.shade200, child: const Icon(Icons.directions_car_rounded, size: 64))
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
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(14)),
                                    child: Text('${_photoIndex + 1} / ${photos.length}', style: const TextStyle(color: Colors.white, fontSize: 12)),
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
                              decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(12)),
                              child: Text(
                                l10n.isAr ? 'بيانات مخزنة مؤقتاً — تعذر تحديث السعر اللحظي.' : 'Cached listing — live refresh temporarily unavailable.',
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
                                    Text(car.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                                    const SizedBox(height: 4),
                                    Text('${l10n.listingId}: #${car.id}', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: Icon(isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: isFav ? const Color(0xFFE11D48) : null),
                                onPressed: () {
                                  if (!context.read<AuthCubit>().state.isAuthenticated) {
                                    context.push('/login');
                                    return;
                                  }
                                  context.read<FavoritesCubit>().toggle(car);
                                },
                              ),
                              IconButton(
                                icon: Icon(Icons.compare_arrows_rounded, color: compareState.contains(car.id) ? Theme.of(context).colorScheme.primary : null),
                                onPressed: () {
                                  context.read<CompareCubit>().toggle(car);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(l10n.isAr ? 'تم تحديث قائمة المقارنة' : 'Comparison list updated')),
                                  );
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            PriceFormatter.formatPrimary(
                              currency: settings.currency,
                              krw: car.priceKrw,
                              usd: car.priceUsd,
                              eur: car.priceEur,
                              yer: car.priceYer,
                            ),
                            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.primary),
                          ),
                          Text('${PriceFormatter.formatKrw(car.priceKrw)} • ${l10n.approxNote}', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                          const SizedBox(height: 18),

                          // Key specs grid (only shows non-null verified fields!)
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              if (car.year != null) _specTile(l10n.year, '${car.year}'),
                              if (car.mileageKm != null) _specTile(l10n.mileage, PriceFormatter.formatMileage(car.mileageKm)),
                              if (car.fuelType != null) _specTile(l10n.fuel, car.fuelType!),
                              if (car.transmission != null) _specTile(l10n.transmission, car.transmission!),
                              if (car.engineCc != null) _specTile(l10n.engine, '${car.engineCc} cc'),
                              if (car.powerPs != null) _specTile('Power', '${car.powerPs} PS'),
                              if (car.color != null) _specTile(l10n.color, car.color!),
                              if (car.drivetrain != null) _specTile(l10n.drivetrain, car.drivetrain!),
                              if (car.bodyType != null) _specTile(l10n.bodyType, car.bodyType!),
                              if (car.seats != null) _specTile(l10n.seats, '${car.seats}'),
                              if (car.interiorColor != null) _specTile(l10n.isAr ? 'اللون الداخلي' : 'Interior', car.interiorColor!),
                              if (car.vin != null && car.vin!.isNotEmpty) _specTile('VIN', car.vin!),
                              if (car.region != null) _specTile(l10n.region, car.region!),
                              if (car.badge != null) _specTile(l10n.isAr ? 'الفئة' : 'Trim', car.badge!),
                            ],
                          ),

                          if (car.inspection != null) ...[
                            const SizedBox(height: 20),
                            Text(l10n.inspectionReport, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 8),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (car.inspection!.accidentFree != null)
                                      Text(car.inspection!.accidentFree!
                                          ? (l10n.isAr ? '✓ خالية من الحوادث حسب التقرير' : '✓ Accident-free per report')
                                          : (l10n.isAr ? '⚠ توجد ملاحظات حوادث في التقرير' : '⚠ Accident records present')),
                                    if (car.inspection!.accidentsCount != null)
                                      Text('${l10n.isAr ? "عدد الحوادث:" : "Accidents:"} ${car.inspection!.accidentsCount}'),
                                    if (car.inspection!.ownerChanges != null)
                                      Text('${l10n.isAr ? "تغييرات المالك:" : "Owner changes:"} ${car.inspection!.ownerChanges}'),
                                    if (car.inspection!.summary != null)
                                      Text(car.inspection!.summary!),
                                  ],
                                ),
                              ),
                            ),
                          ],

                          if (car.options.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            Text(l10n.isAr ? 'المواصفات الإضافية' : 'Additional Options', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: car.options.map((o) => Chip(label: Text(o, style: const TextStyle(fontSize: 12)))).toList(),
                            ),
                          ],

                          if (car.listingUrl != null && car.listingUrl!.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            TextButton.icon(
                              icon: const Icon(Icons.open_in_new_rounded),
                              label: Text(l10n.viewOriginal),
                              onPressed: () => launchUrl(Uri.parse(car.listingUrl!), mode: LaunchMode.externalApplication),
                            ),
                          ],
                          if (car.lastUpdatedAt != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                '${l10n.isAr ? "آخر تحديث:" : "Updated:"} ${car.lastUpdatedAt!.replaceFirst('T', ' ').split('.').first}',
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Bottom action bar: Request / WhatsApp / Chat
              SafeArea(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    border: Border(top: BorderSide(color: Colors.grey.shade300)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: () => _openRequestDialog(context, car),
                          icon: const Icon(Icons.local_shipping_outlined, size: 18),
                          label: Text(l10n.requestCar, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        style: IconButton.styleFrom(backgroundColor: const Color(0xFF16A34A), foregroundColor: Colors.white),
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
          Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
          const SizedBox(height: 2),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  void _openGallery(BuildContext context, List<String> photos, int initialIndex) {
    Navigator.of(context).push(MaterialPageRoute(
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
    ));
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
          SnackBar(content: Text(l10n.isAr
              ? 'لم يُضبط رقم واتساب الإدارة بعد — تم نسخ نص الاستفسار إلى الحافظة.'
              : 'Admin WhatsApp number not set yet — inquiry text copied to clipboard.')),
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
    final conv = await context.read<ChatCubit>().createOrOpenForCar(externalCarId: car.id, carTitle: car.title);
    if (conv != null && mounted) {
      context.push('/chat/${conv.id}?title=${Uri.encodeComponent(car.title)}');
    }
  }

  Future<void> _openRequestDialog(BuildContext context, CarDetail car) async {
    if (!context.read<AuthCubit>().state.isAuthenticated) {
      context.push('/login');
      return;
    }
    final l10n = AppL10n.of(context);
    final cityCtrl = TextEditingController();
    final phoneCtrl = TextEditingController(text: context.read<AuthCubit>().state.user?.phoneNumber ?? '');
    final noteCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.requestCar),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: cityCtrl, decoration: InputDecoration(labelText: l10n.isAr ? 'المدينة في اليمن (مثال: صنعاء / عدن)' : 'Delivery City in Yemen')),
              const SizedBox(height: 10),
              TextField(controller: phoneCtrl, decoration: InputDecoration(labelText: l10n.phone)),
              const SizedBox(height: 10),
              TextField(controller: noteCtrl, maxLines: 2, decoration: InputDecoration(labelText: l10n.isAr ? 'ملاحظات إضافية' : 'Notes')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.shareOrSend)),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final (order, err) = await context.read<RequestsCubit>().submit(
            car: car,
            city: cityCtrl.text.trim(),
            phone: phoneCtrl.text.trim(),
            note: noteCtrl.text.trim(),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(order != null
              ? (l10n.isAr ? 'تم إرسال طلبك بنجاح!' : 'Request submitted successfully!')
              : (err ?? 'Failed'))),
        );
      }
    }
  }
}
