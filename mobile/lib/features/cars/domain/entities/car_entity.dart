import 'package:equatable/equatable.dart';
import '../../../../core/widgets/price_formatter.dart';

class PriceDropInfo extends Equatable {
  final int? previousPriceKrw;
  final double? previousPriceSar;
  final String? droppedAt;

  const PriceDropInfo({
    this.previousPriceKrw,
    this.previousPriceSar,
    this.droppedAt,
  });

  factory PriceDropInfo.fromJson(Map<String, dynamic> j) => PriceDropInfo(
        previousPriceKrw: (j['previousPriceKrw'] as num?)?.toInt(),
        previousPriceSar: (j['previousPriceSar'] as num?)?.toDouble(),
        droppedAt: j['droppedAt']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'previousPriceKrw': previousPriceKrw,
        'previousPriceSar': previousPriceSar,
        'droppedAt': droppedAt,
      };

  @override
  List<Object?> get props => [previousPriceKrw, previousPriceSar, droppedAt];
}

class CarSummary extends Equatable {
  final String id;
  final String provider;
  final String sourceBadge;
  final String title;
  final String titleAr;
  final String brand;
  final String brandAr;
  final String model;
  final String? badge;
  final int? year;
  final String? registrationMonth;
  final int? priceKrw;
  final double? priceSar;
  final double? estimatedLandedSar;
  final double? priceEur;
  final double? priceUsd;
  final double exchangeRateKrwToSar;
  final String exchangeRateUpdatedAt;
  final int? mileageKm;
  final String? fuelType;
  final String? fuelTypeAr;
  final String? transmission;
  final String? transmissionAr;
  final String? bodyType;
  final String? bodyTypeAr;
  final String? color;
  final String? colorAr;
  final String? interiorColor;
  final String? interiorColorAr;
  final String? drivetrain;
  final int? engineCc;
  final int? powerPs;
  final String? region;
  final bool? accidentFree;
  final String? thumbnailUrl;
  final List<String> photos;
  final String? listingUrl;
  final PriceDropInfo? priceDrop;
  final bool isFeatured;
  final bool isSuggested;
  final bool isFavorite;
  final int viewCount;
  final String? lastUpdatedAt;

  const CarSummary({
    required this.id,
    required this.provider,
    this.sourceBadge = 'ENCAR Korea',
    required this.title,
    this.titleAr = '',
    required this.brand,
    this.brandAr = '',
    required this.model,
    this.badge,
    this.year,
    this.registrationMonth,
    this.priceKrw,
    this.priceSar,
    this.estimatedLandedSar,
    this.priceEur,
    this.priceUsd,
    this.exchangeRateKrwToSar = 0.00279,
    this.exchangeRateUpdatedAt = '',
    this.mileageKm,
    this.fuelType,
    this.fuelTypeAr,
    this.transmission,
    this.transmissionAr,
    this.bodyType,
    this.bodyTypeAr,
    this.color,
    this.colorAr,
    this.interiorColor,
    this.interiorColorAr,
    this.drivetrain,
    this.engineCc,
    this.powerPs,
    this.region,
    this.accidentFree,
    this.thumbnailUrl,
    this.photos = const [],
    this.listingUrl,
    this.priceDrop,
    this.isFeatured = false,
    this.isSuggested = false,
    this.isFavorite = false,
    this.viewCount = 0,
    this.lastUpdatedAt,
  });

  String localizedTitle(bool isAr) =>
      (isAr && titleAr.trim().isNotEmpty) ? titleAr : title;

  String localizedBrand(bool isAr) =>
      (isAr && brandAr.trim().isNotEmpty) ? brandAr : brand;

  String? localizedFuel(bool isAr) =>
      (isAr && fuelTypeAr != null && fuelTypeAr!.isNotEmpty) ? fuelTypeAr : fuelType;

  String? localizedTransmission(bool isAr) =>
      (isAr && transmissionAr != null && transmissionAr!.isNotEmpty)
          ? transmissionAr
          : transmission;

  String? localizedBody(bool isAr) =>
      (isAr && bodyTypeAr != null && bodyTypeAr!.isNotEmpty) ? bodyTypeAr : bodyType;

  String? localizedColor(bool isAr) =>
      (isAr && colorAr != null && colorAr!.isNotEmpty) ? colorAr : color;

  String? localizedInteriorColor(bool isAr) =>
      (isAr && interiorColorAr != null && interiorColorAr!.isNotEmpty)
          ? interiorColorAr
          : interiorColor;

  factory CarSummary.fromJson(Map<String, dynamic> j) => CarSummary(
        id: (j['id'] ?? '').toString(),
        provider: (j['provider'] ?? 'EncarApi').toString(),
        sourceBadge: (j['sourceBadge'] ?? 'ENCAR Korea').toString(),
        title: (j['title'] ?? '').toString(),
        titleAr: (j['titleAr'] ?? j['title'] ?? '').toString(),
        brand: (j['brand'] ?? '').toString(),
        brandAr: (j['brandAr'] ?? j['brand'] ?? '').toString(),
        model: (j['model'] ?? '').toString(),
        badge: j['badge']?.toString(),
        year: (j['year'] as num?)?.toInt(),
        registrationMonth: j['registrationMonth']?.toString(),
        priceKrw: (j['priceKrw'] as num?)?.toInt(),
        priceSar: (j['priceSar'] as num?)?.toDouble(),
        estimatedLandedSar: (j['estimatedLandedSar'] as num?)?.toDouble(),
        priceEur: (j['priceEur'] as num?)?.toDouble(),
        priceUsd: (j['priceUsd'] as num?)?.toDouble(),
        exchangeRateKrwToSar: (j['exchangeRateKrwToSar'] as num?)?.toDouble() ?? 0.00279,
        exchangeRateUpdatedAt: (j['exchangeRateUpdatedAt'] ?? '').toString(),
        mileageKm: (j['mileageKm'] as num?)?.toInt(),
        fuelType: j['fuelType']?.toString(),
        fuelTypeAr: j['fuelTypeAr']?.toString(),
        transmission: j['transmission']?.toString(),
        transmissionAr: j['transmissionAr']?.toString(),
        bodyType: j['bodyType']?.toString(),
        bodyTypeAr: j['bodyTypeAr']?.toString(),
        color: j['color']?.toString(),
        colorAr: j['colorAr']?.toString(),
        interiorColor: j['interiorColor']?.toString(),
        interiorColorAr: j['interiorColorAr']?.toString(),
        drivetrain: j['drivetrain']?.toString(),
        engineCc: (j['engineCc'] as num?)?.toInt(),
        powerPs: (j['powerPs'] as num?)?.toInt(),
        region: j['region']?.toString(),
        accidentFree: j['accidentFree'] as bool?,
        thumbnailUrl: j['thumbnailUrl']?.toString(),
        photos: (j['photos'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        listingUrl: j['listingUrl']?.toString(),
        priceDrop: j['priceDrop'] is Map
            ? PriceDropInfo.fromJson(Map<String, dynamic>.from(j['priceDrop'] as Map))
            : null,
        isFeatured: j['isFeatured'] == true,
        isSuggested: j['isSuggested'] == true,
        isFavorite: j['isFavorite'] == true,
        viewCount: (j['viewCount'] as num?)?.toInt() ?? 0,
        lastUpdatedAt: j['lastUpdatedAt']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'provider': provider,
        'sourceBadge': sourceBadge,
        'title': title,
        'titleAr': titleAr,
        'brand': brand,
        'brandAr': brandAr,
        'model': model,
        'badge': badge,
        'year': year,
        'registrationMonth': registrationMonth,
        'priceKrw': priceKrw,
        'priceSar': priceSar,
        'estimatedLandedSar': estimatedLandedSar,
        'priceEur': priceEur,
        'priceUsd': priceUsd,
        'exchangeRateKrwToSar': exchangeRateKrwToSar,
        'exchangeRateUpdatedAt': exchangeRateUpdatedAt,
        'mileageKm': mileageKm,
        'fuelType': fuelType,
        'fuelTypeAr': fuelTypeAr,
        'transmission': transmission,
        'transmissionAr': transmissionAr,
        'bodyType': bodyType,
        'bodyTypeAr': bodyTypeAr,
        'color': color,
        'colorAr': colorAr,
        'interiorColor': interiorColor,
        'interiorColorAr': interiorColorAr,
        'drivetrain': drivetrain,
        'engineCc': engineCc,
        'powerPs': powerPs,
        'region': region,
        'accidentFree': accidentFree,
        'thumbnailUrl': thumbnailUrl,
        'photos': photos,
        'listingUrl': listingUrl,
        'priceDrop': priceDrop?.toJson(),
        'isFeatured': isFeatured,
        'isSuggested': isSuggested,
        'isFavorite': isFavorite,
        'viewCount': viewCount,
        'lastUpdatedAt': lastUpdatedAt,
      };

  @override
  List<Object?> get props => [id, provider, title, year, priceKrw, priceSar, mileageKm, isFavorite];
}

class CarInspection extends Equatable {
  final bool? accidentFree;
  final bool? simpleRepair;
  final int? accidentsCount;
  final int? ownerChanges;
  final int? ownDamageCount;
  final int? otherAccidentsCount;
  final int? ownDamageCostKrw;
  final String? firstRegistrationDate;
  final String? summary;

  const CarInspection({
    this.accidentFree,
    this.simpleRepair,
    this.accidentsCount,
    this.ownerChanges,
    this.ownDamageCount,
    this.otherAccidentsCount,
    this.ownDamageCostKrw,
    this.firstRegistrationDate,
    this.summary,
  });

  factory CarInspection.fromJson(Map<String, dynamic> j) => CarInspection(
        accidentFree: j['accidentFree'] as bool?,
        simpleRepair: j['simpleRepair'] as bool?,
        accidentsCount: (j['accidentsCount'] as num?)?.toInt(),
        ownerChanges: (j['ownerChanges'] as num?)?.toInt(),
        ownDamageCount: (j['ownDamageCount'] as num?)?.toInt(),
        otherAccidentsCount: (j['otherAccidentsCount'] as num?)?.toInt(),
        ownDamageCostKrw: (j['ownDamageCostKrw'] as num?)?.toInt(),
        firstRegistrationDate: j['firstRegistrationDate']?.toString(),
        summary: j['summary']?.toString(),
      );

  @override
  List<Object?> get props =>
      [accidentFree, simpleRepair, accidentsCount, ownerChanges, firstRegistrationDate, summary];
}

class CarDetail extends CarSummary {
  final int? seats;
  final String? vin;
  final String? sellType;
  final String listingStatus;
  final String? listedAt;
  final List<String> options;
  final CarInspection? inspection;
  final SaudiImportBreakdown? importCost;
  final bool isStale;
  final String? whatsAppMessage;
  final String? whatsAppUrl;
  final String dataSourceAttribution;
  final Map<String, String> rawSpecs;

  const CarDetail({
    required super.id,
    required super.provider,
    super.sourceBadge,
    required super.title,
    super.titleAr,
    required super.brand,
    super.brandAr,
    required super.model,
    super.badge,
    super.year,
    super.registrationMonth,
    super.priceKrw,
    super.priceSar,
    super.estimatedLandedSar,
    super.priceEur,
    super.priceUsd,
    super.exchangeRateKrwToSar,
    super.exchangeRateUpdatedAt,
    super.mileageKm,
    super.fuelType,
    super.fuelTypeAr,
    super.transmission,
    super.transmissionAr,
    super.bodyType,
    super.bodyTypeAr,
    super.color,
    super.colorAr,
    super.interiorColor,
    super.interiorColorAr,
    super.drivetrain,
    super.engineCc,
    super.powerPs,
    super.region,
    super.accidentFree,
    super.thumbnailUrl,
    super.photos,
    super.listingUrl,
    super.priceDrop,
    super.isFeatured,
    super.isSuggested,
    super.isFavorite,
    super.viewCount,
    super.lastUpdatedAt,
    this.seats,
    this.vin,
    this.sellType,
    this.listingStatus = 'Available',
    this.listedAt,
    this.options = const [],
    this.inspection,
    this.importCost,
    this.isStale = false,
    this.whatsAppMessage,
    this.whatsAppUrl,
    this.dataSourceAttribution = '',
    this.rawSpecs = const {},
  });

  factory CarDetail.fromJson(Map<String, dynamic> j) {
    final s = CarSummary.fromJson(j);
    final specs = <String, String>{};
    if (j['rawSpecs'] is Map) {
      (j['rawSpecs'] as Map).forEach((k, v) {
        if (v != null) specs[k.toString()] = v.toString();
      });
    }
    return CarDetail(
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
      interiorColor: s.interiorColor ?? j['interiorColor']?.toString(),
      interiorColorAr: s.interiorColorAr ?? j['interiorColorAr']?.toString(),
      drivetrain: s.drivetrain,
      engineCc: s.engineCc,
      powerPs: s.powerPs,
      region: s.region,
      accidentFree: s.accidentFree,
      thumbnailUrl: s.thumbnailUrl,
      photos: s.photos,
      listingUrl: s.listingUrl,
      priceDrop: s.priceDrop,
      isFeatured: s.isFeatured,
      isSuggested: s.isSuggested,
      isFavorite: s.isFavorite,
      viewCount: s.viewCount,
      lastUpdatedAt: s.lastUpdatedAt,
      seats: (j['seats'] as num?)?.toInt(),
      vin: j['vin']?.toString(),
      sellType: j['sellType']?.toString(),
      listingStatus: (j['listingStatus'] ?? 'Available').toString(),
      listedAt: j['listedAt']?.toString(),
      options: (j['options'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      inspection: j['inspection'] is Map
          ? CarInspection.fromJson(Map<String, dynamic>.from(j['inspection'] as Map))
          : null,
      importCost: j['importCost'] is Map
          ? SaudiImportBreakdown.fromJson(Map<String, dynamic>.from(j['importCost'] as Map))
          : null,
      isStale: j['isStale'] == true,
      whatsAppMessage: j['whatsAppMessage']?.toString(),
      whatsAppUrl: j['whatsAppUrl']?.toString(),
      dataSourceAttribution: (j['dataSourceAttribution'] ?? '').toString(),
      rawSpecs: specs,
    );
  }
}

class ShowroomCarItem extends Equatable {
  final String id;
  final String titleAr;
  final String titleEn;
  final String brand;
  final String brandAr;
  final String model;
  final String? trim;
  final int year;
  final String condition; // used | new | zero_km
  final String availability; // available | reserved | sold
  final double priceSar;
  final int mileageKm;
  final String fuelType;
  final String transmission;
  final String cityAr;
  final String cityEn;
  final String? vin;
  final String? descriptionAr;
  final String? descriptionEn;
  final List<String> photos;
  final String? whatsAppUrl;

  const ShowroomCarItem({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.brand,
    required this.brandAr,
    required this.model,
    this.trim,
    required this.year,
    required this.condition,
    required this.availability,
    required this.priceSar,
    required this.mileageKm,
    required this.fuelType,
    required this.transmission,
    required this.cityAr,
    required this.cityEn,
    this.vin,
    this.descriptionAr,
    this.descriptionEn,
    this.photos = const [],
    this.whatsAppUrl,
  });

  factory ShowroomCarItem.fromJson(Map<String, dynamic> j) => ShowroomCarItem(
        id: (j['id'] ?? '').toString(),
        titleAr: (j['title_ar'] ?? j['titleAr'] ?? '').toString(),
        titleEn: (j['title_en'] ?? j['titleEn'] ?? j['title_ar'] ?? '').toString(),
        brand: (j['brand'] ?? '').toString(),
        brandAr: (j['brandAr'] ?? j['brand'] ?? '').toString(),
        model: (j['model'] ?? '').toString(),
        trim: j['trim']?.toString(),
        year: int.tryParse((j['year'] ?? '2024').toString()) ?? 2024,
        condition: (j['condition'] ?? 'used').toString(),
        availability: (j['availability'] ?? 'available').toString(),
        priceSar: double.tryParse((j['price_sar'] ?? j['priceSar'] ?? '0').toString()) ?? 0,
        mileageKm: int.tryParse((j['mileage_km'] ?? j['mileageKm'] ?? '0').toString()) ?? 0,
        fuelType: (j['fuel_type'] ?? j['fuelType'] ?? 'Gasoline').toString(),
        transmission: (j['transmission'] ?? 'Automatic').toString(),
        cityAr: (j['city_ar'] ?? j['cityAr'] ?? 'الرياض').toString(),
        cityEn: (j['city_en'] ?? j['cityEn'] ?? 'Riyadh').toString(),
        vin: j['vin']?.toString(),
        descriptionAr: (j['description_ar'] ?? j['descriptionAr'])?.toString(),
        descriptionEn: (j['description_en'] ?? j['descriptionEn'])?.toString(),
        photos: (j['photos'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        whatsAppUrl: j['whatsAppUrl']?.toString(),
      );

  CarSummary toCarSummary() => CarSummary(
        id: id,
        provider: 'LocalShowroom',
        sourceBadge: 'LocalShowroom',
        title: titleEn.isEmpty ? titleAr : titleEn,
        titleAr: titleAr,
        brand: brand,
        brandAr: brandAr,
        model: model,
        year: year,
        priceSar: priceSar,
        mileageKm: mileageKm,
        fuelType: fuelType,
        transmission: transmission,
        thumbnailUrl: photos.isNotEmpty ? photos.first : null,
        photos: photos,
      );

  @override
  List<Object?> get props => [id, titleAr, priceSar, condition, availability];
}

class BrandSummary extends Equatable {
  final String name;
  final String displayNameAr;
  final int count;
  const BrandSummary({required this.name, required this.displayNameAr, this.count = 0});

  factory BrandSummary.fromJson(Map<String, dynamic> j) => BrandSummary(
        name: (j['name'] ?? '').toString(),
        displayNameAr: (j['displayNameAr'] ?? '').toString(),
        count: (j['count'] as num?)?.toInt() ?? 0,
      );

  @override
  List<Object?> get props => [name, count];
}

class HomeFeed extends Equatable {
  final List<CarSummary> heroCars;
  final List<CarSummary> featured;
  final List<CarSummary> latest;
  final List<CarSummary> mostViewed;
  final List<CarSummary> specialOffers;
  final List<CarSummary> recommended;
  final List<ShowroomCarItem> localShowroom;
  final List<BrandSummary> brands;
  final bool isProviderConfigured;
  final String? providerErrorCode;
  final String? providerNotice;
  final bool fromCache;
  final bool isStale;
  final String? lastUpdatedAt;
  final double exchangeRateKrwToSar;
  final String exchangeRateUpdatedAt;

  const HomeFeed({
    this.heroCars = const [],
    this.featured = const [],
    this.latest = const [],
    this.mostViewed = const [],
    this.specialOffers = const [],
    this.recommended = const [],
    this.localShowroom = const [],
    this.brands = const [],
    this.isProviderConfigured = false,
    this.providerErrorCode,
    this.providerNotice,
    this.fromCache = false,
    this.isStale = false,
    this.lastUpdatedAt,
    this.exchangeRateKrwToSar = 0.00279,
    this.exchangeRateUpdatedAt = '',
  });

  factory HomeFeed.fromJson(Map<String, dynamic> j) {
    List<CarSummary> list(String k) => (j[k] as List? ?? const [])
        .map((e) => CarSummary.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return HomeFeed(
      heroCars: list('heroCars'),
      featured: list('featured'),
      latest: list('latest'),
      mostViewed: list('mostViewed'),
      specialOffers: list('specialOffers'),
      recommended: list('recommended'),
      localShowroom: (j['localShowroom'] as List? ?? const [])
          .map((e) => ShowroomCarItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      brands: (j['brands'] as List? ?? const [])
          .map((e) => BrandSummary.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      isProviderConfigured: j['isProviderConfigured'] == true,
      providerErrorCode: j['providerErrorCode']?.toString(),
      providerNotice: j['providerNotice']?.toString(),
      fromCache: j['fromCache'] == true,
      isStale: j['isStale'] == true,
      lastUpdatedAt: j['lastUpdatedAt']?.toString(),
      exchangeRateKrwToSar: (j['exchangeRateKrwToSar'] as num?)?.toDouble() ?? 0.00279,
      exchangeRateUpdatedAt: (j['exchangeRateUpdatedAt'] ?? '').toString(),
    );
  }

  @override
  List<Object?> get props => [
        isProviderConfigured,
        providerErrorCode,
        latest.length,
        featured.length,
        localShowroom.length,
      ];
}

class CarFilter extends Equatable {
  final String? q;
  final String? manufacturer;
  final String? model;
  final int? yearFrom;
  final int? yearTo;
  final double? priceFromSar;
  final double? priceToSar;
  final int? mileageFrom;
  final int? mileageTo;
  final String? fuel;
  final String? transmission;
  final String? bodyType;
  final int? engineCcFrom;
  final int? engineCcTo;
  final String? color;
  final String? interiorColor;
  final String? drivetrain;
  final String? condition;
  final int? seats;
  final String sort;

  const CarFilter({
    this.q,
    this.manufacturer,
    this.model,
    this.yearFrom,
    this.yearTo,
    this.priceFromSar,
    this.priceToSar,
    this.mileageFrom,
    this.mileageTo,
    this.fuel,
    this.transmission,
    this.bodyType,
    this.engineCcFrom,
    this.engineCcTo,
    this.color,
    this.interiorColor,
    this.drivetrain,
    this.condition,
    this.seats,
    this.sort = 'newest',
  });

  bool get hasActiveFilters =>
      (manufacturer != null && manufacturer!.isNotEmpty) ||
      (model != null && model!.isNotEmpty) ||
      yearFrom != null ||
      yearTo != null ||
      priceFromSar != null ||
      priceToSar != null ||
      mileageTo != null ||
      fuel != null ||
      transmission != null ||
      bodyType != null ||
      color != null ||
      interiorColor != null ||
      drivetrain != null ||
      seats != null ||
      condition != null;

  CarFilter copyWith({
    String? q,
    String? manufacturer,
    String? model,
    int? yearFrom,
    int? yearTo,
    double? priceFromSar,
    double? priceToSar,
    int? mileageFrom,
    int? mileageTo,
    String? fuel,
    String? transmission,
    String? bodyType,
    int? engineCcFrom,
    int? engineCcTo,
    String? color,
    String? interiorColor,
    String? drivetrain,
    String? condition,
    int? seats,
    String? sort,
  }) =>
      CarFilter(
        q: q ?? this.q,
        manufacturer: manufacturer ?? this.manufacturer,
        model: model ?? this.model,
        yearFrom: yearFrom ?? this.yearFrom,
        yearTo: yearTo ?? this.yearTo,
        priceFromSar: priceFromSar ?? this.priceFromSar,
        priceToSar: priceToSar ?? this.priceToSar,
        mileageFrom: mileageFrom ?? this.mileageFrom,
        mileageTo: mileageTo ?? this.mileageTo,
        fuel: fuel ?? this.fuel,
        transmission: transmission ?? this.transmission,
        bodyType: bodyType ?? this.bodyType,
        engineCcFrom: engineCcFrom ?? this.engineCcFrom,
        engineCcTo: engineCcTo ?? this.engineCcTo,
        color: color ?? this.color,
        interiorColor: interiorColor ?? this.interiorColor,
        drivetrain: drivetrain ?? this.drivetrain,
        condition: condition ?? this.condition,
        seats: seats ?? this.seats,
        sort: sort ?? this.sort,
      );

  Map<String, dynamic> toQueryParams({int page = 0, int count = 24, String lang = 'ar'}) {
    final map = <String, dynamic>{
      'action': 'search',
      'page': page,
      'count': count,
      'sort': sort,
      'lang': lang,
    };
    void add(String k, dynamic v) {
      if (v != null && v.toString().trim().isNotEmpty) map[k] = v;
    }

    add('q', q);
    add('manufacturer', manufacturer);
    add('model', model);
    add('yearFrom', yearFrom);
    add('yearTo', yearTo);
    add('priceFromSar', priceFromSar);
    add('priceToSar', priceToSar);
    add('mileageFrom', mileageFrom);
    add('mileageTo', mileageTo);
    add('fuel', fuel);
    add('transmission', transmission);
    add('bodyType', bodyType);
    add('engineCcFrom', engineCcFrom);
    add('engineCcTo', engineCcTo);
    add('color', color);
    add('interiorColor', interiorColor);
    add('drivetrain', drivetrain);
    add('condition', condition);
    add('seats', seats);
    return map;
  }

  @override
  List<Object?> get props => [
        q,
        manufacturer,
        model,
        yearFrom,
        yearTo,
        priceFromSar,
        priceToSar,
        mileageFrom,
        mileageTo,
        fuel,
        transmission,
        bodyType,
        engineCcFrom,
        engineCcTo,
        color,
        interiorColor,
        drivetrain,
        condition,
        seats,
        sort,
      ];
}
