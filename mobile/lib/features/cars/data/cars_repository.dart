import '../../../../core/error/failures.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/services/encar_mapper.dart';
import '../../../../core/services/fcm_push_service.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../notifications/data/notifications_repository.dart';
import '../domain/entities/car_entity.dart';

class CarsPageResult {
  final int total;
  final int page;
  final List<CarSummary> results;
  final bool fromCache;
  final bool isStale;
  final String? lastUpdatedAt;
  final String? notice;

  const CarsPageResult({
    required this.total,
    required this.page,
    required this.results,
    this.fromCache = false,
    this.isStale = false,
    this.lastUpdatedAt,
    this.notice,
  });
}

class SavedSearchItem {
  final String id;
  final String title;
  final String? manufacturer;
  final String? model;
  final int? yearFrom;
  final int? yearTo;
  final double? minPriceSar;
  final double? maxPriceSar;
  final bool notifyPush;
  final List<String> alertedCarIds;
  final String createdAt;

  const SavedSearchItem({
    required this.id,
    required this.title,
    this.manufacturer,
    this.model,
    this.yearFrom,
    this.yearTo,
    this.minPriceSar,
    this.maxPriceSar,
    required this.notifyPush,
    this.alertedCarIds = const [],
    required this.createdAt,
  });

  factory SavedSearchItem.fromMap(Map<String, dynamic> m) => SavedSearchItem(
        id: (m['id'] ?? '').toString(),
        title: (m['title'] ?? '').toString(),
        manufacturer: m['manufacturer']?.toString(),
        model: m['model']?.toString(),
        yearFrom: (m['year_from'] as num?)?.toInt(),
        yearTo: (m['year_to'] as num?)?.toInt(),
        minPriceSar: (m['min_price_sar'] as num?)?.toDouble(),
        maxPriceSar: (m['max_price_sar'] as num?)?.toDouble(),
        notifyPush: m['notify_push'] != false,
        alertedCarIds:
            (m['alerted_car_ids'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        createdAt: (m['created_at'] ?? '').toString(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'manufacturer': manufacturer,
        'model': model,
        'year_from': yearFrom,
        'year_to': yearTo,
        'min_price_sar': minPriceSar,
        'max_price_sar': maxPriceSar,
        'notify_push': notifyPush,
        'alerted_car_ids': alertedCarIds,
        'created_at': createdAt,
      };
}

/// Direct ENCAR API Repository + Local Offline Fallback (Zero Supabase!).
class CarsRepository {
  static const List<BrandSummary> _popularBrands = [
    BrandSummary(name: 'Hyundai', displayNameAr: 'هيونداي'),
    BrandSummary(name: 'Kia', displayNameAr: 'كيا'),
    BrandSummary(name: 'Genesis', displayNameAr: 'جينيسيس'),
    BrandSummary(name: 'Toyota', displayNameAr: 'تويوتا'),
    BrandSummary(name: 'Lexus', displayNameAr: 'لكزس'),
    BrandSummary(name: 'Mercedes-Benz', displayNameAr: 'مرسيدس بنز'),
    BrandSummary(name: 'BMW', displayNameAr: 'بي إم دبليو'),
    BrandSummary(name: 'Audi', displayNameAr: 'أودي'),
    BrandSummary(name: 'Land Rover', displayNameAr: 'لاند روفر'),
    BrandSummary(name: 'Porsche', displayNameAr: 'بورش'),
    BrandSummary(name: 'Volkswagen', displayNameAr: 'فولكس واجن'),
    BrandSummary(name: 'KG Mobility', displayNameAr: 'كي جي موبيليتي'),
  ];

  final ApiClient _api;
  final SecureStorageService _storage;
  final NotificationsRepository _notifs;
  final FcmPushService _localPush;

  CarsRepository(this._api, this._storage, this._notifs, this._localPush);

  Future<(HomeFeed?, AppFailure?)> getHomeFeed(String lang, {bool forceRefresh = false}) async {
    _api.syncFxRatesIfStale();
    // Single cached batch request (count=100) powers ALL Home sections within the 100/day quota!
    final (batch, err) = await searchCars(
      const CarFilter(sort: 'newest'),
      page: 0,
      count: 100,
      lang: lang,
      forceRefresh: forceRefresh,
    );

    if (err != null || batch == null) {
      return (null, err);
    }

    final all = batch.results;
    final withPhotos = all.where((c) => c.thumbnailUrl != null && c.thumbnailUrl!.isNotEmpty).toList();
    final heroCars = withPhotos.take(5).toList();
    final specialOffers = [
      ...all.where((c) => c.priceDrop != null),
      ...all.where((c) => c.priceSar != null && c.priceDrop == null).toList()
        ..sort((a, b) => (a.priceSar ?? 0).compareTo(b.priceSar ?? 0)),
    ].take(10).toList();
    final recommended = all.where((c) => (c.year ?? 0) >= 2022).take(10).toList();
    final latest = all.take(12).toList();

    final brands = _popularBrands.map((b) {
      final cnt = all.where((c) => c.brand.toLowerCase() == b.name.toLowerCase()).length;
      return BrandSummary(name: b.name, displayNameAr: b.displayNameAr, count: cnt);
    }).toList();

    return (
      HomeFeed(
        heroCars: heroCars,
        featured: withPhotos.skip(2).take(10).toList(),
        latest: latest,
        mostViewed: all.where((c) => c.priceDrop != null).take(8).toList(),
        specialOffers: specialOffers,
        recommended: recommended.isEmpty ? withPhotos.take(8).toList() : recommended,
        localShowroom: const [],
        brands: brands,
        isProviderConfigured: true,
        fromCache: batch.fromCache,
        isStale: batch.isStale,
        lastUpdatedAt: batch.lastUpdatedAt,
        providerNotice: batch.isStale
            ? (lang == 'ar'
                ? 'عرض آخر نسخة محفوظة محلياً (غير متصل بالإنترنت أو تم بلوغ الحد اليومي).'
                : 'Showing offline cached listings.')
            : null,
        exchangeRateKrwToSar: _storage.getKrwToSarRate(),
        exchangeRateUpdatedAt: _storage.getFxUpdatedAt(),
      ),
      null,
    );
  }

  Future<(CarsPageResult?, AppFailure?)> searchCars(
    CarFilter filter, {
    int page = 0,
    int count = 24,
    String lang = 'ar',
    bool forceRefresh = false,
  }) async {
    final sarRate = _storage.getKrwToSarRate();
    final usdRate = _storage.getKrwToUsdRate();
    final eurRate = _storage.getKrwToEurRate();
    final fxUpdated = _storage.getFxUpdatedAt();

    final qp = <String, dynamic>{
      'page': page < 0 ? 0 : page,
      'count': count.clamp(1, 500),
    };
    if (filter.manufacturer != null && filter.manufacturer!.trim().isNotEmpty) {
      qp['manufacturer'] = filter.manufacturer!.trim();
    }
    if (filter.model != null && filter.model!.trim().isNotEmpty) {
      qp['model'] = filter.model!.trim();
    }
    if (filter.q != null && filter.q!.trim().isNotEmpty) {
      qp['q'] = filter.q!.trim();
      await _pushSearchHistory(filter.q!.trim());
    }
    final fuel = EncarMapper.normalizeFuelParam(filter.fuel);
    if (fuel != null) qp['fuel'] = fuel;
    if (filter.transmission != null && filter.transmission!.trim().isNotEmpty) {
      qp['transmission'] = filter.transmission!.trim().toLowerCase();
    }
    if (filter.color != null && filter.color!.trim().isNotEmpty) {
      qp['color'] = filter.color!.trim();
    }
    if (filter.seats != null) qp['seats'] = filter.seats;
    if (filter.yearFrom != null) qp['yearFrom'] = filter.yearFrom;
    if (filter.yearTo != null) qp['yearTo'] = filter.yearTo;
    if (filter.mileageFrom != null) qp['mileageFrom'] = filter.mileageFrom;
    if (filter.mileageTo != null) qp['mileageTo'] = filter.mileageTo;

    // Convert SAR price filters to EUR for encar-api.com upstream query params
    if (filter.priceFromSar != null && sarRate > 0) {
      qp['priceFrom'] = ((filter.priceFromSar! / sarRate) * eurRate).floor();
    }
    if (filter.priceToSar != null && sarRate > 0) {
      qp['priceTo'] = ((filter.priceToSar! / sarRate) * eurRate).ceil();
    }
    if (filter.sort == 'priceAsc' || filter.sort == 'priceDesc') {
      qp['sort'] = filter.sort;
    }

    final (raw, fromCache, isStale, cachedAt, failure) = await _api.getCachedEncarJson(
      '/cars',
      queryParameters: qp,
      forceRefresh: forceRefresh,
    );

    if (failure != null || raw == null) {
      return (null, failure);
    }

    final favIds = _storage.loadFavoritesJson().map((e) => e['id']?.toString() ?? '').toSet();
    final resultsRaw = (raw['results'] as List?) ?? const [];
    var items = <CarSummary>[];
    for (final entry in resultsRaw) {
      if (entry is Map) {
        final mapped = EncarMapper.mapSummary(
          Map<String, dynamic>.from(entry),
          krwToSarRate: sarRate,
          krwToUsdRate: usdRate,
          krwToEurRate: eurRate,
          fxUpdatedAt: fxUpdated,
          fetchedAtIso: cachedAt,
        );
        if (mapped != null) {
          items.add(
            favIds.contains(mapped.id)
                ? CarSummary.fromJson({...mapped.toJson(), 'isFavorite': true})
                : mapped,
          );
        }
      }
    }

    items = _applyLocalFiltersAndSort(items, filter);

    if (!fromCache && items.isNotEmpty) {
      await _evaluateLocalAlerts(items);
    }

    return (
      CarsPageResult(
        total: (raw['total'] as num?)?.toInt() ?? items.length,
        page: (raw['page'] as num?)?.toInt() ?? page,
        results: items,
        fromCache: fromCache,
        isStale: isStale,
        lastUpdatedAt: cachedAt,
        notice: isStale
            ? (lang == 'ar'
                ? 'تم عرض البيانات المحفوظة مؤقتاً على الهاتف لعدم توفر الاتصال حالياً.'
                : 'Showing offline cached listings.')
            : null,
      ),
      null,
    );
  }

  Future<(CarDetail?, AppFailure?)> getCarDetails(String id, {String lang = 'ar'}) async {
    final sarRate = _storage.getKrwToSarRate();
    final usdRate = _storage.getKrwToUsdRate();
    final eurRate = _storage.getKrwToEurRate();
    final fxUpdated = _storage.getFxUpdatedAt();
    final waNumber = _storage.getWhatsAppNumber();

    final (raw, _, isStale, _, failure) = await _api.getCachedEncarJson(
      '/car',
      queryParameters: {'id': id},
    );

    if (raw != null && failure == null) {
      final root = raw['car'] is Map ? Map<String, dynamic>.from(raw['car'] as Map) : raw;
      final detail = EncarMapper.mapDetail(
        root,
        fallbackId: id,
        krwToSarRate: sarRate,
        krwToUsdRate: usdRate,
        krwToEurRate: eurRate,
        fxUpdatedAt: fxUpdated,
        whatsAppNumber: waNumber,
        isStale: isStale,
      );
      return (detail, null);
    }

    // Offline Fallback: if this car is saved in local Favorites on the phone, show it cleanly!
    final favMatch = _storage.loadFavoritesJson().where((e) => e['id']?.toString() == id).firstOrNull;
    if (favMatch != null && failure?.isSoldOrRemoved != true) {
      final s = CarSummary.fromJson({...favMatch, 'isFavorite': true});
      final priceDisplay = s.priceSar != null
          ? '${s.priceSar!.round()} SAR'
          : (s.priceKrw != null ? '₩${s.priceKrw}' : 'N/A');
      final waMsg =
          'السلام عليكم، أرغب بالاستفسار عن السيارة التالية عبر تطبيق كوريانا:\n\n'
          'Vehicle: ${s.title}\nBrand: ${s.brand}\nModel: ${s.model}\nYear: ${s.year ?? "N/A"}\n'
          'Price: $priceDisplay\nListing ID: ${s.id}\nVehicle URL: ${s.listingUrl ?? "N/A"}\n\n'
          'أرجو تزويدي بالتفاصيل وعرض السعر الشامل للاستيراد والتوصيل إلى المملكة العربية السعودية.';
      final digits = waNumber.replaceAll(RegExp(r'\D'), '');
      return (
        CarDetail(
          id: s.id,
          provider: s.provider,
          sourceBadge: s.sourceBadge,
          title: s.title,
          titleAr: s.titleAr,
          brand: s.brand,
          brandAr: s.brandAr,
          model: s.model,
          badge: s.badge,
          year: s.year,
          registrationMonth: s.registrationMonth,
          priceKrw: s.priceKrw,
          priceSar: s.priceSar,
          estimatedLandedSar: s.estimatedLandedSar,
          priceEur: s.priceEur,
          priceUsd: s.priceUsd,
          exchangeRateKrwToSar: s.exchangeRateKrwToSar,
          exchangeRateUpdatedAt: s.exchangeRateUpdatedAt,
          mileageKm: s.mileageKm,
          fuelType: s.fuelType,
          fuelTypeAr: s.fuelTypeAr,
          transmission: s.transmission,
          transmissionAr: s.transmissionAr,
          bodyType: s.bodyType,
          bodyTypeAr: s.bodyTypeAr,
          color: s.color,
          colorAr: s.colorAr,
          interiorColor: s.interiorColor,
          interiorColorAr: s.interiorColorAr,
          drivetrain: s.drivetrain,
          engineCc: s.engineCc,
          powerPs: s.powerPs,
          region: s.region,
          thumbnailUrl: s.thumbnailUrl,
          photos: s.photos,
          listingUrl: s.listingUrl,
          priceDrop: s.priceDrop,
          isFavorite: true,
          isStale: true,
          whatsAppMessage: waMsg,
          whatsAppUrl: digits.isNotEmpty
              ? 'https://wa.me/$digits?text=${Uri.encodeComponent(waMsg)}'
              : null,
          dataSourceAttribution: 'Saved offline in Phone Favorites',
        ),
        null,
      );
    }

    return (null, failure);
  }

  Future<List<ShowroomCarItem>> getLocalShowroomCars() async => const [];

  Future<List<String>> getSearchHistory() async => _storage.loadSearchHistory();

  Future<void> clearSearchHistory() async => _storage.saveSearchHistory(const []);

  Future<void> _pushSearchHistory(String q) async {
    final list = _storage.loadSearchHistory().toList();
    list.remove(q);
    list.insert(0, q);
    if (list.length > 12) list.removeRange(12, list.length);
    await _storage.saveSearchHistory(list);
  }

  Future<List<SavedSearchItem>> getSavedSearches() async =>
      _storage.loadSavedSearchesJson().map(SavedSearchItem.fromMap).toList();

  Future<AppFailure?> createSavedSearch({
    required String title,
    required CarFilter filter,
    bool notifyPush = true,
  }) async {
    final rows = _storage.loadSavedSearchesJson();
    rows.insert(0, {
      'id': 'ss_${DateTime.now().millisecondsSinceEpoch}',
      'title': title.trim(),
      'manufacturer': filter.manufacturer,
      'model': filter.model,
      'year_from': filter.yearFrom,
      'year_to': filter.yearTo,
      'min_price_sar': filter.priceFromSar,
      'max_price_sar': filter.priceToSar,
      'notify_push': notifyPush,
      'alerted_car_ids': const <String>[],
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    await _storage.saveSavedSearchesJson(rows);
    return null;
  }

  Future<void> deleteSavedSearch(String id) async {
    final rows = _storage.loadSavedSearchesJson();
    rows.removeWhere((e) => e['id']?.toString() == id);
    await _storage.saveSavedSearchesJson(rows);
  }

  Future<(Map<String, dynamic>?, AppFailure?)> getAdminDiagnostics() async =>
      (await _api.getDiagnostics(), null);

  Future<(int?, AppFailure?)> testLiveCount() async {
    final (raw, _, _, _, err) = await _api.getCachedEncarJson('/count', forceRefresh: true);
    if (err != null || raw == null) return (null, err);
    return ((raw['total'] as num?)?.toInt() ?? (raw['count'] as num?)?.toInt(), null);
  }

  Future<int> clearLocalCache() => _storage.clearApiCache();

  List<CarSummary> _applyLocalFiltersAndSort(List<CarSummary> items, CarFilter f) {
    var seq = items.toList();
    if (f.bodyType != null && f.bodyType!.isNotEmpty) {
      final bt = f.bodyType!.toLowerCase();
      seq = seq.where((c) => (c.bodyType ?? '').toLowerCase() == bt).toList();
    }
    if (f.interiorColor != null && f.interiorColor!.isNotEmpty) {
      final ic = f.interiorColor!.toLowerCase();
      seq = seq.where((c) => (c.interiorColor ?? '').toLowerCase().contains(ic)).toList();
    }
    if (f.drivetrain != null && f.drivetrain!.isNotEmpty) {
      final dt = f.drivetrain!.toLowerCase();
      seq = seq.where((c) => (c.drivetrain ?? '').toLowerCase() == dt).toList();
    }
    if (f.engineCcFrom != null) {
      seq = seq.where((c) => c.engineCc != null && c.engineCc! >= f.engineCcFrom!).toList();
    }
    if (f.engineCcTo != null) {
      seq = seq.where((c) => c.engineCc != null && c.engineCc! <= f.engineCcTo!).toList();
    }
    if (f.priceFromSar != null) {
      seq = seq.where((c) => c.priceSar != null && c.priceSar! >= f.priceFromSar!).toList();
    }
    if (f.priceToSar != null) {
      seq = seq.where((c) => c.priceSar != null && c.priceSar! <= f.priceToSar!).toList();
    }

    switch (f.sort) {
      case 'priceAsc':
        seq.sort((a, b) => (a.priceKrw ?? 1 << 62).compareTo(b.priceKrw ?? 1 << 62));
        break;
      case 'priceDesc':
        seq.sort((a, b) => (b.priceKrw ?? 0).compareTo(a.priceKrw ?? 0));
        break;
      case 'mileageAsc':
        seq.sort((a, b) => (a.mileageKm ?? 1 << 30).compareTo(b.mileageKm ?? 1 << 30));
        break;
      case 'yearDesc':
        seq.sort((a, b) => (b.year ?? 0).compareTo(a.year ?? 0));
        break;
      case 'yearAsc':
        seq.sort((a, b) => (a.year ?? 9999).compareTo(b.year ?? 9999));
        break;
      case 'oldest':
        seq = seq.reversed.toList();
        break;
    }
    return seq;
  }

  Future<void> _evaluateLocalAlerts(List<CarSummary> freshCars) async {
    try {
      final prefs = await _notifs.fetchPreferences();

      // 1. Saved search local alerts
      if (prefs.newCars) {
        final ssRows = _storage.loadSavedSearchesJson();
        var dirty = false;
        for (final row in ssRows) {
          final ss = SavedSearchItem.fromMap(row);
          if (!ss.notifyPush) continue;
          final match = freshCars.where((c) =>
              !ss.alertedCarIds.contains(c.id) &&
              (ss.manufacturer == null || c.brand.toLowerCase() == ss.manufacturer!.toLowerCase()) &&
              (ss.model == null ||
                  c.model.toLowerCase().contains(ss.model!.toLowerCase()) ||
                  c.title.toLowerCase().contains(ss.model!.toLowerCase())) &&
              (ss.yearFrom == null || (c.year != null && c.year! >= ss.yearFrom!)) &&
              (ss.yearTo == null || (c.year != null && c.year! <= ss.yearTo!)) &&
              (ss.minPriceSar == null || (c.priceSar != null && c.priceSar! >= ss.minPriceSar!)) &&
              (ss.maxPriceSar == null || (c.priceSar != null && c.priceSar! <= ss.maxPriceSar!))).firstOrNull;
          if (match != null) {
            final updatedIds = [...ss.alertedCarIds, match.id];
            row['alerted_car_ids'] = updatedIds;
            dirty = true;
            await _notifs.addLocalNotification(
              UserNotificationItem(
                id: 'n_${DateTime.now().millisecondsSinceEpoch}_${match.id}',
                category: 'NewCars',
                titleAr: 'سيارة مطابقة لبحثك: ${ss.title}',
                titleEn: 'Match for your search: ${ss.title}',
                bodyAr: '${match.localizedTitle(true)} — ${match.priceSar?.round() ?? 0} ر.س',
                bodyEn: '${match.title} — ${match.priceSar?.round() ?? 0} SAR',
                targetType: 'car',
                targetId: match.id,
                isRead: false,
                fcmDelivered: false,
                createdAt: DateTime.now().toUtc().toIso8601String(),
              ),
            );
            await _localPush.showLocalAlert(
              id: match.id.hashCode,
              title: 'سيارة مطابقة لبحثك: ${ss.title}',
              body: '${match.localizedTitle(true)} — ${match.priceSar?.round() ?? 0} ر.س',
              targetType: 'car',
              targetId: match.id,
            );
          }
        }
        if (dirty) await _storage.saveSavedSearchesJson(ssRows);
      }

      // 2. Favorite price-drop local alerts
      if (prefs.priceDrop) {
        final favRows = _storage.loadFavoritesJson();
        var favDirty = false;
        for (final fav in favRows) {
          final fid = fav['id']?.toString() ?? '';
          final oldKrw = (fav['priceKrw'] as num?)?.toInt();
          if (fid.isEmpty || oldKrw == null) continue;
          final live = freshCars.where((c) => c.id == fid && c.priceKrw != null).firstOrNull;
          if (live != null && live.priceKrw! < oldKrw) {
            fav['priceKrw'] = live.priceKrw;
            fav['priceSar'] = live.priceSar;
            favDirty = true;
            await _notifs.addLocalNotification(
              UserNotificationItem(
                id: 'pd_${DateTime.now().millisecondsSinceEpoch}_$fid',
                category: 'PriceDrop',
                titleAr: 'انخفاض سعر سيارة في مفضلتك!',
                titleEn: 'Price drop on your favorite car!',
                bodyAr: '${live.localizedTitle(true)} أصبحت ${live.priceSar?.round() ?? 0} ر.س',
                bodyEn: '${live.title} dropped to ${live.priceSar?.round() ?? 0} SAR',
                targetType: 'car',
                targetId: fid,
                isRead: false,
                fcmDelivered: false,
                createdAt: DateTime.now().toUtc().toIso8601String(),
              ),
            );
            await _localPush.showLocalAlert(
              id: fid.hashCode,
              title: 'انخفاض سعر في مفضلتك!',
              body: '${live.localizedTitle(true)} — ${live.priceSar?.round() ?? 0} ر.س',
              targetType: 'car',
              targetId: fid,
            );
          }
        }
        if (favDirty) await _storage.saveFavoritesJson(favRows);
      }
    } catch (_) {}
  }
}
