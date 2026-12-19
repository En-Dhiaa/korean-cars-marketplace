import 'package:equatable/equatable.dart';

class PriceDropInfo extends Equatable {
  final int? previousPriceKrw;
  final double? previousPriceEur;
  final String? droppedAt;
  const PriceDropInfo({this.previousPriceKrw, this.previousPriceEur, this.droppedAt});

  factory PriceDropInfo.fromJson(Map<String, dynamic> j) => PriceDropInfo(
        previousPriceKrw: (j['previousPriceKrw'] as num?)?.toInt(),
        previousPriceEur: (j['previousPriceEur'] as num?)?.toDouble(),
        droppedAt: j['droppedAt']?.toString(),
      );

  @override
  List<Object?> get props => [previousPriceKrw, previousPriceEur, droppedAt];
}

class CarSummary extends Equatable {
  final String id;
  final String provider;
  final String title;
  final String brand;
  final String model;
  final String? badge;
  final int? year;
  final int? priceKrw;
  final double? priceEur;
  final double? priceUsd;
  final double? priceYer;
  final int? mileageKm;
  final String? fuelType;
  final String? transmission;
  final String? bodyType;
  final String? color;
  final String? drivetrain;
  final int? engineCc;
  final int? powerPs;
  final int? powerKw;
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
    required this.title,
    required this.brand,
    required this.model,
    this.badge,
    this.year,
    this.priceKrw,
    this.priceEur,
    this.priceUsd,
    this.priceYer,
    this.mileageKm,
    this.fuelType,
    this.transmission,
    this.bodyType,
    this.color,
    this.drivetrain,
    this.engineCc,
    this.powerPs,
    this.powerKw,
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

  factory CarSummary.fromJson(Map<String, dynamic> j) => CarSummary(
        id: (j['id'] ?? '').toString(),
        provider: (j['provider'] ?? 'EncarApi').toString(),
        title: (j['title'] ?? '').toString(),
        brand: (j['brand'] ?? '').toString(),
        model: (j['model'] ?? '').toString(),
        badge: j['badge']?.toString(),
        year: (j['year'] as num?)?.toInt(),
        priceKrw: (j['priceKrw'] as num?)?.toInt(),
        priceEur: (j['priceEur'] as num?)?.toDouble(),
        priceUsd: (j['priceUsd'] as num?)?.toDouble(),
        priceYer: (j['priceYer'] as num?)?.toDouble(),
        mileageKm: (j['mileageKm'] as num?)?.toInt(),
        fuelType: j['fuelType']?.toString(),
        transmission: j['transmission']?.toString(),
        bodyType: j['bodyType']?.toString(),
        color: j['color']?.toString(),
        drivetrain: j['drivetrain']?.toString(),
        engineCc: (j['engineCc'] as num?)?.toInt(),
        powerPs: (j['powerPs'] as num?)?.toInt(),
        powerKw: (j['powerKw'] as num?)?.toInt(),
        region: j['region']?.toString(),
        accidentFree: j['accidentFree'] as bool?,
        thumbnailUrl: j['thumbnailUrl']?.toString(),
        photos: (j['photos'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        listingUrl: j['listingUrl']?.toString(),
        priceDrop: j['priceDrop'] is Map ? PriceDropInfo.fromJson(Map<String, dynamic>.from(j['priceDrop'] as Map)) : null,
        isFeatured: j['isFeatured'] == true,
        isSuggested: j['isSuggested'] == true,
        isFavorite: j['isFavorite'] == true,
        viewCount: (j['viewCount'] as num?)?.toInt() ?? 0,
        lastUpdatedAt: j['lastUpdatedAt']?.toString(),
      );

  @override
  List<Object?> get props => [id, provider, title, year, priceKrw, mileageKm, isFavorite];
}

class CarInspection extends Equatable {
  final bool? accidentFree;
  final int? accidentsCount;
  final int? ownerChanges;
  final int? ownDamageCount;
  final int? ownDamageCostKrw;
  final String? summary;

  const CarInspection({
    this.accidentFree,
    this.accidentsCount,
    this.ownerChanges,
    this.ownDamageCount,
    this.ownDamageCostKrw,
    this.summary,
  });

  factory CarInspection.fromJson(Map<String, dynamic> j) => CarInspection(
        accidentFree: j['accidentFree'] as bool?,
        accidentsCount: (j['accidentsCount'] as num?)?.toInt(),
        ownerChanges: (j['ownerChanges'] as num?)?.toInt(),
        ownDamageCount: (j['ownDamageCount'] as num?)?.toInt(),
        ownDamageCostKrw: (j['ownDamageCostKrw'] as num?)?.toInt(),
        summary: j['summary']?.toString(),
      );

  @override
  List<Object?> get props => [accidentFree, accidentsCount, ownerChanges, summary];
}

class CarDetail extends CarSummary {
  final int? seats;
  final String? interiorColor;
  final String? vin;
  final String? condition;
  final List<String> options;
  final CarInspection? inspection;
  final bool isStale;
  final String? whatsAppMessage;
  final String? whatsAppUrl;
  final String dataSourceAttribution;
  final Map<String, String> rawSpecs;

  const CarDetail({
    required super.id,
    required super.provider,
    required super.title,
    required super.brand,
    required super.model,
    super.badge,
    super.year,
    super.priceKrw,
    super.priceEur,
    super.priceUsd,
    super.priceYer,
    super.mileageKm,
    super.fuelType,
    super.transmission,
    super.bodyType,
    super.color,
    super.drivetrain,
    super.engineCc,
    super.powerPs,
    super.powerKw,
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
    this.interiorColor,
    this.vin,
    this.condition,
    this.options = const [],
    this.inspection,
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
      title: s.title,
      brand: s.brand,
      model: s.model,
      badge: s.badge,
      year: s.year,
      priceKrw: s.priceKrw,
      priceEur: s.priceEur,
      priceUsd: s.priceUsd,
      priceYer: s.priceYer,
      mileageKm: s.mileageKm,
      fuelType: s.fuelType,
      transmission: s.transmission,
      bodyType: s.bodyType,
      color: s.color,
      drivetrain: s.drivetrain,
      engineCc: s.engineCc,
      powerPs: s.powerPs,
      powerKw: s.powerKw,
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
      interiorColor: j['interiorColor']?.toString(),
      vin: j['vin']?.toString(),
      condition: j['condition']?.toString(),
      options: (j['options'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      inspection: j['inspection'] is Map ? CarInspection.fromJson(Map<String, dynamic>.from(j['inspection'] as Map)) : null,
      isStale: j['isStale'] == true,
      whatsAppMessage: j['whatsAppMessage']?.toString(),
      whatsAppUrl: j['whatsAppUrl']?.toString(),
      dataSourceAttribution: (j['dataSourceAttribution'] ?? '').toString(),
      rawSpecs: specs,
    );
  }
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
  final List<CarSummary> featured;
  final List<CarSummary> latest;
  final List<CarSummary> mostViewed;
  final List<CarSummary> specialOffers;
  final List<CarSummary> suggested;
  final List<BrandSummary> brands;
  final bool isProviderConfigured;
  final String? providerErrorCode;
  final String? providerNotice;
  final bool fromCache;
  final bool isStale;
  final String? lastUpdatedAt;

  const HomeFeed({
    this.featured = const [],
    this.latest = const [],
    this.mostViewed = const [],
    this.specialOffers = const [],
    this.suggested = const [],
    this.brands = const [],
    this.isProviderConfigured = false,
    this.providerErrorCode,
    this.providerNotice,
    this.fromCache = false,
    this.isStale = false,
    this.lastUpdatedAt,
  });

  factory HomeFeed.fromJson(Map<String, dynamic> j) {
    List<CarSummary> list(String k) => (j[k] as List? ?? const [])
        .map((e) => CarSummary.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return HomeFeed(
      featured: list('featured'),
      latest: list('latest'),
      mostViewed: list('mostViewed'),
      specialOffers: list('specialOffers'),
      suggested: list('suggested'),
      brands: (j['brands'] as List? ?? const [])
          .map((e) => BrandSummary.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      isProviderConfigured: j['isProviderConfigured'] == true,
      providerErrorCode: j['providerErrorCode']?.toString(),
      providerNotice: j['providerNotice']?.toString(),
      fromCache: j['fromCache'] == true,
      isStale: j['isStale'] == true,
      lastUpdatedAt: j['lastUpdatedAt']?.toString(),
    );
  }

  @override
  List<Object?> get props => [isProviderConfigured, providerErrorCode, latest.length, featured.length];
}

class CarFilter extends Equatable {
  final String? q;
  final String? manufacturer;
  final String? model;
  final int? yearFrom;
  final int? yearTo;
  final double? priceFromEur;
  final double? priceToEur;
  final int? mileageFrom;
  final int? mileageTo;
  final String? fuel;
  final String? transmission;
  final String? bodyType;
  final int? engineCcFrom;
  final int? engineCcTo;
  final String? color;
  final String? drivetrain;
  final String? condition;
  final int? seats;
  final String sort; // newest | oldest | priceAsc | priceDesc | mileageAsc | yearDesc | yearAsc

  const CarFilter({
    this.q,
    this.manufacturer,
    this.model,
    this.yearFrom,
    this.yearTo,
    this.priceFromEur,
    this.priceToEur,
    this.mileageFrom,
    this.mileageTo,
    this.fuel,
    this.transmission,
    this.bodyType,
    this.engineCcFrom,
    this.engineCcTo,
    this.color,
    this.drivetrain,
    this.condition,
    this.seats,
    this.sort = 'newest',
  });

  CarFilter copyWith({
    String? q,
    String? manufacturer,
    String? model,
    int? yearFrom,
    int? yearTo,
    double? priceFromEur,
    double? priceToEur,
    int? mileageFrom,
    int? mileageTo,
    String? fuel,
    String? transmission,
    String? bodyType,
    int? engineCcFrom,
    int? engineCcTo,
    String? color,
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
        priceFromEur: priceFromEur ?? this.priceFromEur,
        priceToEur: priceToEur ?? this.priceToEur,
        mileageFrom: mileageFrom ?? this.mileageFrom,
        mileageTo: mileageTo ?? this.mileageTo,
        fuel: fuel ?? this.fuel,
        transmission: transmission ?? this.transmission,
        bodyType: bodyType ?? this.bodyType,
        engineCcFrom: engineCcFrom ?? this.engineCcFrom,
        engineCcTo: engineCcTo ?? this.engineCcTo,
        color: color ?? this.color,
        drivetrain: drivetrain ?? this.drivetrain,
        condition: condition ?? this.condition,
        seats: seats ?? this.seats,
        sort: sort ?? this.sort,
      );

  Map<String, dynamic> toQueryParams({int page = 0, int count = 24, String lang = 'ar'}) {
    final map = <String, dynamic>{'page': page, 'count': count, 'sort': sort, 'lang': lang};
    void add(String k, dynamic v) {
      if (v != null && v.toString().trim().isNotEmpty) map[k] = v;
    }
    add('q', q);
    add('manufacturer', manufacturer);
    add('model', model);
    add('yearFrom', yearFrom);
    add('yearTo', yearTo);
    add('priceFromEur', priceFromEur);
    add('priceToEur', priceToEur);
    add('mileageFrom', mileageFrom);
    add('mileageTo', mileageTo);
    add('fuel', fuel);
    add('transmission', transmission);
    add('bodyType', bodyType);
    add('engineCcFrom', engineCcFrom);
    add('engineCcTo', engineCcTo);
    add('color', color);
    add('drivetrain', drivetrain);
    add('condition', condition);
    add('seats', seats);
    return map;
  }

  @override
  List<Object?> get props => [
        q, manufacturer, model, yearFrom, yearTo, priceFromEur, priceToEur,
        mileageFrom, mileageTo, fuel, transmission, bodyType, engineCcFrom, engineCcTo,
        color, drivetrain, condition, seats, sort,
      ];
}
