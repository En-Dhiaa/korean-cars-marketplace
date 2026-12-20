import '../config/app_config.dart';
import '../widgets/price_formatter.dart';
import '../../features/cars/domain/entities/car_entity.dart';

/// Translates and maps live https://api.encar-api.com/api JSON payloads accurately.
/// Guards against all 4 silent ENCAR API pitfalls:
/// 1. Price is in units of 10,000 KRW (never read raw Price directly).
/// 2. FormYear holds the plain model year ("2024"); Year is YYYYMM registration month (202412).
/// 3. Use en/de translated blocks + Arabic automotive dictionary.
/// 4. Photo/Photos are relative paths prefixed with https://ci.encar.com (+ 001.jpg for Photo).
class EncarMapper {
  static const Map<String, String> _brandsAr = {
    'hyundai': 'هيونداي',
    'kia': 'كيا',
    'genesis': 'جينيسيس',
    'mercedes-benz': 'مرسيدس بنز',
    'bmw': 'بي إم دبليو',
    'audi': 'أودي',
    'toyota': 'تويوتا',
    'lexus': 'لكزس',
    'land rover': 'لاند روفر',
    'porsche': 'بورش',
    'volkswagen': 'فولكس واجن',
    'kg mobility': 'كي جي موبيليتي',
    'ssangyong': 'سانغ يونغ',
    'chevrolet': 'شيفروليه',
    'renault korea': 'رينو كوريا',
    'tesla': 'تسلا',
    'volvo': 'فولفو',
    'jeep': 'جيب',
    'ford': 'فورد',
    'mini': 'ميني',
    'honda': 'هوندا',
    'nissan': 'نيسان',
  };

  static const Map<String, String> _fuelsAr = {
    'gasoline': 'بنزين',
    'petrol': 'بنزين',
    'diesel': 'ديزل',
    'hybrid': 'هايبرد',
    'gasoline hybrid': 'بنزين هايبرد',
    'diesel hybrid': 'ديزل هايبرد',
    'lpg hybrid': 'غاز هايبرد',
    'electric': 'كهربائي',
    'lpg': 'غاز LPG',
    'hydrogen': 'هيدروجين',
  };

  static const Map<String, String> _transAr = {
    'automatic': 'أوتوماتيك',
    'auto': 'أوتوماتيك',
    '오토': 'أوتوماتيك',
    'manual': 'عادي',
    '수동': 'عادي',
    'cvt': 'أوتوماتيك CVT',
    'dct': 'دبل كلتش DCT',
    'semi-auto': 'نصف أوتوماتيك',
  };

  static const Map<String, String> _colorsAr = {
    'white': 'أبيض',
    'pearl white': 'أبيض لؤلؤي',
    'black': 'أسود',
    'silver': 'فضي',
    'gray': 'رمادي',
    'grey': 'رمادي',
    'blue': 'أزرق',
    'navy': 'كحلي',
    'red': 'أحمر',
    'brown': 'بني',
    'beige': 'بيج',
    'green': 'أخضر',
    'gold': 'ذهبي',
    'yellow': 'أصفر',
    'orange': 'برتقالي',
    '청색': 'أزرق',
    '청색 계열': 'أزرق',
    '검정색': 'أسود',
    '흰색': 'أبيض',
    '진주색': 'أبيض لؤلؤي',
    '은색': 'فضي',
    '쥐색': 'رمادي',
    '갈색': 'بني',
  };

  static const Map<String, String> _bodiesAr = {
    'sedan': 'سيدان',
    'suv': 'دفع رباعي SUV',
    'rv': 'عائلية RV',
    'compact': 'مدمجة',
    '소형차': 'مدمجة',
    '경차': 'اقتصادية مدمجة',
    '중형차': 'سيدان متوسطة',
    '준중형차': 'سيدان مدمجة',
    '대형차': 'كبيرة فاخرة',
    'mid-size': 'متوسطة الحجم',
    'full-size': 'كبيرة فاخرة',
    'hatchback': 'هاتشباك',
    'coupe': 'كوبيه',
    'convertible': 'كشف',
    'van': 'فان',
    'mpv': 'عائلية MPV',
    'pickup': 'بيك أب',
    'wagon': 'واجن',
  };

  static const Map<String, String> _bodyKoToEn = {
    '소형차': 'Compact',
    '경차': 'Compact',
    '준중형차': 'Sedan',
    '중형차': 'Sedan',
    '대형차': 'Full-size',
    'SUV': 'SUV',
    'RV': 'SUV',
    '승합': 'Van',
    '화물': 'Pickup',
  };

  static const Map<String, String> _transKoToEn = {
    '오토': 'Automatic',
    '수동': 'Manual',
  };

  static const Map<String, String> _colorKoToEn = {
    '청색': 'Blue',
    '청색 계열': 'Blue',
    '검정색': 'Black',
    '흰색': 'White',
    '진주색': 'Pearl White',
    '은색': 'Silver',
    '쥐색': 'Gray',
    '갈색': 'Brown',
  };

  static String translateBrandAr(String? v) {
    if (v == null || v.trim().isEmpty) return '';
    return _brandsAr[v.trim().toLowerCase()] ?? v.trim();
  }

  static String? translateFuelAr(String? v) =>
      v == null || v.trim().isEmpty ? null : (_fuelsAr[v.trim().toLowerCase()] ?? v.trim());

  static String? translateTransAr(String? v) =>
      v == null || v.trim().isEmpty ? null : (_transAr[v.trim().toLowerCase()] ?? v.trim());

  static String? translateColorAr(String? v) =>
      v == null || v.trim().isEmpty ? null : (_colorsAr[v.trim().toLowerCase()] ?? v.trim());

  static String? translateBodyAr(String? v) =>
      v == null || v.trim().isEmpty ? null : (_bodiesAr[v.trim().toLowerCase()] ?? v.trim());

  static String? normalizeFuelParam(String? fuel) {
    if (fuel == null || fuel.trim().isEmpty) return null;
    switch (fuel.trim().toLowerCase()) {
      case 'petrol':
      case 'gasoline':
      case 'benzin':
      case 'بنزين':
        return 'gasoline';
      case 'diesel':
      case 'ديزل':
        return 'diesel';
      case 'hybrid':
      case 'هايبرد':
        return 'hybrid';
      case 'electric':
      case 'ev':
      case 'كهربائي':
        return 'electric';
      case 'lpg':
      case 'غاز':
        return 'lpg';
      default:
        return fuel.trim().toLowerCase();
    }
  }

  static CarSummary? mapSummary(
    Map<String, dynamic> el, {
    required double krwToSarRate,
    required double krwToUsdRate,
    required double krwToEurRate,
    required String fxUpdatedAt,
    String? fetchedAtIso,
  }) {
    final id = _str(el['Id']) ?? _str(el['id']);
    if (id == null || id.isEmpty) return null;

    final en = _obj(el['en']);
    final de = _obj(el['de']);
    String? tr(String k) => _str(en?[k]) ?? _str(de?[k]);

    final brand = tr('manufacturer') ?? _str(el['Manufacturer']) ?? '';
    final model = tr('model') ?? _str(el['Model']) ?? '';
    var badge = tr('badge') ?? _str(el['Badge']);
    final badgeDetail = tr('badgeDetail');
    if (badgeDetail != null && badgeDetail.isNotEmpty) {
      badge = (badge == null || badge.isEmpty) ? badgeDetail : '$badge $badgeDetail';
    }

    final fuel = tr('fuelType') ?? _str(el['FuelType']);
    final rawTrans = tr('transmission') ?? _str(el['Transmission']) ?? _str(el['transmission']);
    final trans = _transKoToEn[rawTrans] ?? rawTrans;
    final rawColor = tr('color') ?? _str(el['Color']) ?? _str(el['color']);
    final color = _colorKoToEn[rawColor] ?? rawColor;
    final rawSeatColor = tr('seatColor');
    final interiorColor = _colorKoToEn[rawSeatColor] ?? rawSeatColor;
    final rawBody = tr('body') ?? _str(el['BodyType']) ?? _str(el['bodyType']);
    final body = _bodyKoToEn[rawBody] ?? rawBody;

    // 1. CRITICAL: Price is in units of 10,000 KRW.
    final rawPriceUnit = _num(el['Price']) ?? _num(el['price']);
    final int? priceKrw =
        rawPriceUnit != null && rawPriceUnit > 0 ? (rawPriceUnit * 10000).round() : null;
    final double? priceSar =
        priceKrw != null && krwToSarRate > 0 ? (priceKrw * krwToSarRate).roundToDouble() : null;
    final double? priceUsd =
        priceKrw != null && krwToUsdRate > 0 ? (priceKrw * krwToUsdRate).roundToDouble() : null;
    final double? priceEur = _num(el['priceEur']) ??
        (priceKrw != null && krwToEurRate > 0 ? (priceKrw * krwToEurRate).roundToDouble() : null);

    final landedSar = priceKrw != null
        ? SaudiImportBreakdown.calculateLocal(
            priceKrw: priceKrw,
            explicitSar: priceSar,
            bodyType: body,
            krwToSarRate: krwToSarRate,
            updatedAt: fxUpdatedAt,
          ).totalEstimatedLandedSar
        : null;

    // 2. CRITICAL: FormYear is plain year ("2024"); Year is YYYYMM registration month (202412).
    final (year, regMonth) = _parseFormYearAndReg(
      _str(el['FormYear']),
      _str(el['Year']),
    );

    final photos = _extractPhotos(el);
    final enTitle = tr('title');
    final title = (enTitle != null && enTitle.isNotEmpty)
        ? enTitle
        : [brand, model, badge].where((e) => e != null && e.isNotEmpty).join(' ').trim();
    final brandAr = translateBrandAr(brand);
    final titleAr = (brand.isNotEmpty && brandAr.isNotEmpty)
        ? title.replaceFirst(RegExp(RegExp.escape(brand), caseSensitive: false), brandAr)
        : title;

    PriceDropInfo? priceDrop;
    final pd = _obj(el['priceDrop']);
    if (pd != null) {
      final prevUnit = _num(pd['previousPrice']);
      final prevKrw = prevUnit != null ? (prevUnit * 10000).round() : null;
      priceDrop = PriceDropInfo(
        previousPriceKrw: prevKrw,
        previousPriceSar: prevKrw != null ? (prevKrw * krwToSarRate).roundToDouble() : null,
        droppedAt: _str(pd['droppedAt']),
      );
    }

    final rawCc = _int(el['displacementCc']) ??
        _int(el['Displacement']) ??
        _int(el['engineCc']) ??
        _int(el['displacement']);

    return CarSummary(
      id: id,
      provider: 'EncarApi',
      sourceBadge: 'ENCAR Korea',
      title: title.isEmpty ? 'Vehicle #$id' : title,
      titleAr: titleAr.isEmpty ? 'سيارة #$id' : titleAr,
      brand: brand,
      brandAr: brandAr,
      model: model,
      badge: badge,
      year: year,
      registrationMonth: regMonth,
      priceKrw: priceKrw,
      priceSar: priceSar,
      estimatedLandedSar: landedSar,
      priceEur: priceEur,
      priceUsd: priceUsd,
      exchangeRateKrwToSar: krwToSarRate,
      exchangeRateUpdatedAt: fxUpdatedAt,
      mileageKm: _int(el['Mileage']) ?? _int(el['mileage']),
      fuelType: fuel,
      fuelTypeAr: translateFuelAr(fuel),
      transmission: trans,
      transmissionAr: translateTransAr(trans),
      bodyType: body,
      bodyTypeAr: translateBodyAr(body),
      color: color,
      colorAr: translateColorAr(color),
      interiorColor: interiorColor,
      interiorColorAr: translateColorAr(interiorColor),
      drivetrain: _str(el['Drivetrain']) ?? _str(el['drivetrain']),
      engineCc: (rawCc != null && rawCc > 0 && fuel?.toLowerCase() != 'electric') ? rawCc : null,
      powerPs: _int(el['powerPs']),
      region: tr('region') ?? _str(el['OfficeCityState']) ?? _str(el['region']),
      thumbnailUrl: photos.isNotEmpty ? photos.first : null,
      photos: photos,
      listingUrl: 'https://fem.encar.com/cars/detail/$id',
      priceDrop: priceDrop,
      lastUpdatedAt: fetchedAtIso ?? DateTime.now().toUtc().toIso8601String(),
    );
  }

  static CarDetail mapDetail(
    Map<String, dynamic> el, {
    required String fallbackId,
    required double krwToSarRate,
    required double krwToUsdRate,
    required double krwToEurRate,
    required String fxUpdatedAt,
    required String whatsAppNumber,
    bool isStale = false,
  }) {
    final summary = mapSummary(
          el,
          krwToSarRate: krwToSarRate,
          krwToUsdRate: krwToUsdRate,
          krwToEurRate: krwToEurRate,
          fxUpdatedAt: fxUpdatedAt,
        ) ??
        CarSummary(
          id: fallbackId,
          provider: 'EncarApi',
          title: 'Vehicle #$fallbackId',
          brand: '',
          model: '',
        );

    final details = _obj(el['details']);
    final rawTrans = _str(details?['transmission']) ?? summary.transmission;
    final trans = _transKoToEn[rawTrans] ?? rawTrans;
    final rawColor = _str(details?['color']) ?? summary.color;
    final color = _colorKoToEn[rawColor] ?? rawColor;
    final rawSeatColor = _str(details?['seatColor']) ?? summary.interiorColor;
    final interiorColor = _colorKoToEn[rawSeatColor] ?? rawSeatColor;
    final rawBody = _str(details?['body']) ?? summary.bodyType;
    final body = _bodyKoToEn[rawBody] ?? rawBody;
    final disp = _int(details?['displacement']) ?? summary.engineCc;
    final engineCc = (disp != null && disp > 0 && summary.fuelType?.toLowerCase() != 'electric')
        ? disp
        : null;

    final rawSpecs = <String, String>{};
    if (details != null) {
      details.forEach((k, v) {
        if (v != null && (v is String || v is num || v is bool)) {
          rawSpecs[k] = v.toString();
        }
      });
    }

    final options = <String>[];
    final rawOpts = el['options'];
    if (rawOpts is List) {
      for (final o in rawOpts) {
        String? label;
        if (o is String) {
          label = o;
        } else if (o is Map) {
          label = _str(o['nameEn']) ?? _str(o['nameDe']) ?? _str(o['name']);
        }
        if (label != null && label.isNotEmpty && !options.contains(label)) {
          options.add(label);
        }
      }
    }

    CarInspection? inspection;
    bool? accidentFree = summary.accidentFree;
    final inspObj = _obj(el['inspection']);
    final histObj = _obj(el['history']);
    if (inspObj != null || histObj != null) {
      final notes = <String>[];
      bool? accFree;
      bool? simpleRepair;
      if (inspObj != null) {
        if (inspObj['accident'] is bool) {
          accFree = !(inspObj['accident'] as bool);
          accidentFree = accFree;
        }
        if (inspObj['simpleRepair'] is bool) {
          simpleRepair = inspObj['simpleRepair'] as bool;
        }
      }

      int? ownAcc, otherAcc, ownCost, ownerChanges;
      String? firstReg;
      if (histObj != null) {
        ownAcc = _int(histObj['ownAccidents']);
        otherAcc = _int(histObj['otherAccidents']);
        ownCost = _int(histObj['ownAccidentCost']);
        ownerChanges = _int(histObj['ownerChanges']);
        firstReg = _str(histObj['firstRegistration']);
        if ((_int(histObj['totalLoss']) ?? 0) > 0) notes.add('Total loss record');
        if ((_int(histObj['floodTotalLoss']) ?? 0) > 0 ||
            (_int(histObj['floodPartialLoss']) ?? 0) > 0) {
          notes.add('Flood record');
        }
        if ((_int(histObj['theft']) ?? 0) > 0) notes.add('Theft record');
        if (histObj['usedAsRental'] == true) notes.add('Previously used as rental');
        if (histObj['usedCommercially'] == true) notes.add('Previously used commercially');
      }

      inspection = CarInspection(
        accidentFree: accFree,
        simpleRepair: simpleRepair,
        accidentsCount: (ownAcc != null || otherAcc != null) ? (ownAcc ?? 0) + (otherAcc ?? 0) : null,
        ownDamageCount: ownAcc,
        otherAccidentsCount: otherAcc,
        ownDamageCostKrw: ownCost,
        ownerChanges: ownerChanges,
        firstRegistrationDate: firstReg ?? _str(details?['firstRegistration']),
        summary: notes.isEmpty ? null : notes.join(' • '),
      );
    }

    final importCost = summary.priceKrw != null
        ? SaudiImportBreakdown.calculateLocal(
            priceKrw: summary.priceKrw,
            explicitSar: summary.priceSar,
            bodyType: body,
            krwToSarRate: krwToSarRate,
            updatedAt: fxUpdatedAt,
          )
        : null;

    final priceDisplay = summary.priceSar != null
        ? '${PriceFormatter.formatSar(summary.priceSar, isAr: false)} (${PriceFormatter.formatKrw(summary.priceKrw)})'
        : 'Contact for price';

    final waMsg =
        'السلام عليكم، أرغب بالاستفسار عن السيارة التالية عبر تطبيق كوريانا:\n\n'
        'Vehicle: ${summary.title}\n'
        'Brand: ${summary.brand}\n'
        'Model: ${summary.model}\n'
        'Year: ${summary.year ?? "N/A"}\n'
        'Price: $priceDisplay\n'
        'Listing ID: ${summary.id}\n'
        'Vehicle URL: ${summary.listingUrl ?? "N/A"}\n\n'
        'أرجو تزويدي بالتفاصيل وعرض السعر الشامل للاستيراد والتوصيل إلى المملكة العربية السعودية.';

    final digits = whatsAppNumber.replaceAll(RegExp(r'\D'), '');
    final waUrl = digits.isNotEmpty
        ? 'https://wa.me/$digits?text=${Uri.encodeComponent(waMsg)}'
        : null;

    final available = el['available'] is bool ? (el['available'] as bool) : true;

    return CarDetail(
      id: summary.id,
      provider: 'EncarApi',
      sourceBadge: 'ENCAR Korea',
      title: summary.title,
      titleAr: summary.titleAr,
      brand: summary.brand,
      brandAr: summary.brandAr,
      model: summary.model,
      badge: summary.badge,
      year: summary.year,
      registrationMonth: summary.registrationMonth,
      priceKrw: summary.priceKrw,
      priceSar: summary.priceSar,
      estimatedLandedSar: importCost?.totalEstimatedLandedSar ?? summary.estimatedLandedSar,
      priceEur: summary.priceEur,
      priceUsd: summary.priceUsd,
      exchangeRateKrwToSar: krwToSarRate,
      exchangeRateUpdatedAt: fxUpdatedAt,
      mileageKm: summary.mileageKm,
      fuelType: summary.fuelType,
      fuelTypeAr: summary.fuelTypeAr,
      transmission: trans,
      transmissionAr: translateTransAr(trans),
      bodyType: body,
      bodyTypeAr: translateBodyAr(body),
      color: color,
      colorAr: translateColorAr(color),
      interiorColor: interiorColor,
      interiorColorAr: translateColorAr(interiorColor),
      drivetrain: _str(details?['drive']) ?? summary.drivetrain,
      engineCc: engineCc,
      powerPs: summary.powerPs,
      region: summary.region,
      accidentFree: accidentFree,
      thumbnailUrl: summary.thumbnailUrl,
      photos: summary.photos,
      listingUrl: summary.listingUrl,
      priceDrop: summary.priceDrop,
      lastUpdatedAt: summary.lastUpdatedAt,
      seats: _int(details?['seats']),
      vin: _str(details?['vin']),
      sellType: _str(_obj(el['en'])?['sellType']) ?? _str(el['SellType']),
      listingStatus: _str(el['status']) ?? (available ? 'Available' : 'Sold'),
      listedAt: _str(el['postedAt']),
      options: options,
      inspection: inspection,
      importCost: importCost,
      isStale: isStale,
      whatsAppMessage: waMsg,
      whatsAppUrl: waUrl,
      dataSourceAttribution: 'encar-api.com (Direct Live Connection)',
      rawSpecs: rawSpecs,
    );
  }

  static List<String> _extractPhotos(Map<String, dynamic> el) {
    final urls = <String>[];
    final photos = el['Photos'];
    if (photos is List) {
      final items = <(int order, String url)>[];
      for (var i = 0; i < photos.length; i++) {
        final p = photos[i];
        String? raw;
        var ord = i + 1;
        if (p is String) {
          raw = p;
        } else if (p is Map) {
          raw = _str(p['location']) ?? _str(p['url']);
          ord = _int(p['ordering']) ?? (i + 1);
        }
        final norm = _normalizePhoto(raw, appendDefault: false);
        if (norm != null) items.add((ord, norm));
      }
      items.sort((a, b) => a.$1.compareTo(b.$1));
      for (final item in items) {
        if (!urls.contains(item.$2)) urls.add(item.$2);
      }
    }
    if (urls.isEmpty) {
      final single = _str(el['Photo']) ?? _str(el['photo']);
      final norm = _normalizePhoto(single, appendDefault: true);
      if (norm != null) urls.add(norm);
    }
    return urls;
  }

  static String? _normalizePhoto(String? raw, {required bool appendDefault}) {
    if (raw == null || raw.trim().isEmpty) return null;
    var path = raw.trim();
    if (appendDefault &&
        !RegExp(r'\.(jpg|jpeg|png|webp)(\?|$)', caseSensitive: false).hasMatch(path)) {
      path += '001.jpg';
    }
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    if (!path.startsWith('/')) path = '/$path';
    return '${AppConfig.encarImageHost}$path';
  }

  static (int?, String?) _parseFormYearAndReg(String? formYear, String? rawYear) {
    int? year;
    String? regMonth;
    if (rawYear != null && rawYear.trim().isNotEmpty) {
      final c = rawYear.trim();
      if (c.length >= 6) {
        final ry = int.tryParse(c.substring(0, 4));
        final rm = int.tryParse(c.substring(4, 6));
        if (ry != null && ry > 1950 && ry < 2100 && rm != null && rm >= 1 && rm <= 12) {
          year = ry;
          regMonth = '${ry.toString().padLeft(4, '0')}-${rm.toString().padLeft(2, '0')}';
        }
      } else if (c.length == 4) {
        year = int.tryParse(c);
      }
    }
    // FormYear ALWAYS takes precedence for model year per encar-api.com specification!
    if (formYear != null && formYear.trim().length >= 4) {
      final fy = int.tryParse(formYear.trim().substring(0, 4));
      if (fy != null && fy > 1950 && fy < 2100) year = fy;
    }
    return (year, regMonth);
  }

  static Map<String, dynamic>? _obj(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : null;

  static String? _str(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  static int? _int(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim());
    return null;
  }

  static double? _num(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.trim());
    return null;
  }
}
