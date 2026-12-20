import 'package:equatable/equatable.dart';

class AdminUserProfile extends Equatable {
  final String id;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String? avatarUrl;
  final String authProvider;
  final String role;
  final String preferredLanguage;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? lastLoginAt;

  const AdminUserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    this.avatarUrl,
    required this.authProvider,
    required this.role,
    required this.preferredLanguage,
    required this.isActive,
    required this.createdAt,
    this.lastLoginAt,
  });

  bool get isAdmin => role == 'admin';
  bool get isStaffOrAdmin => role == 'admin' || role == 'staff';

  factory AdminUserProfile.fromMap(Map<String, dynamic> map, {String? roleOverride}) {
    return AdminUserProfile(
      id: (map['id'] ?? '').toString(),
      fullName: (map['full_name'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      phoneNumber: (map['phone_number'] ?? '').toString(),
      avatarUrl: map['avatar_url']?.toString(),
      authProvider: (map['auth_provider'] ?? 'email').toString(),
      role: roleOverride ?? (map['role'] ?? 'customer').toString(),
      preferredLanguage: (map['preferred_language'] ?? 'ar').toString(),
      isActive: map['is_active'] != false,
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ?? DateTime.now(),
      lastLoginAt: map['last_login_at'] != null
          ? DateTime.tryParse(map['last_login_at'].toString())
          : null,
    );
  }

  @override
  List<Object?> get props => [id, email, role, isActive, fullName, phoneNumber];
}

class ShowroomVehicle extends Equatable {
  final String id;
  final String titleAr;
  final String titleEn;
  final String brand;
  final String model;
  final String? trim;
  final int year;
  final String condition; // used | new | zero_km
  final String availability; // available | reserved | sold
  final double priceSar;
  final int mileageKm;
  final String fuelType;
  final String transmission;
  final int? engineCc;
  final String? exteriorColor;
  final String? interiorColor;
  final String? bodyType;
  final String cityAr;
  final String cityEn;
  final String? vin;
  final String? descriptionAr;
  final String? descriptionEn;
  final List<String> photos;
  final List<String> options;
  final bool isFeatured;
  final DateTime createdAt;

  const ShowroomVehicle({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.brand,
    required this.model,
    this.trim,
    required this.year,
    required this.condition,
    required this.availability,
    required this.priceSar,
    required this.mileageKm,
    required this.fuelType,
    required this.transmission,
    this.engineCc,
    this.exteriorColor,
    this.interiorColor,
    this.bodyType,
    required this.cityAr,
    required this.cityEn,
    this.vin,
    this.descriptionAr,
    this.descriptionEn,
    required this.photos,
    required this.options,
    required this.isFeatured,
    required this.createdAt,
  });

  factory ShowroomVehicle.fromMap(Map<String, dynamic> m) {
    List<String> parseList(dynamic raw) {
      if (raw is List) return raw.map((e) => e.toString()).toList();
      return const [];
    }

    return ShowroomVehicle(
      id: (m['id'] ?? '').toString(),
      titleAr: (m['title_ar'] ?? '').toString(),
      titleEn: (m['title_en'] ?? '').toString(),
      brand: (m['brand'] ?? '').toString(),
      model: (m['model'] ?? '').toString(),
      trim: m['trim']?.toString(),
      year: int.tryParse((m['year'] ?? '2024').toString()) ?? 2024,
      condition: (m['condition'] ?? 'used').toString(),
      availability: (m['availability'] ?? 'available').toString(),
      priceSar: double.tryParse((m['price_sar'] ?? '0').toString()) ?? 0,
      mileageKm: int.tryParse((m['mileage_km'] ?? '0').toString()) ?? 0,
      fuelType: (m['fuel_type'] ?? 'Gasoline').toString(),
      transmission: (m['transmission'] ?? 'Automatic').toString(),
      engineCc: m['engine_cc'] != null ? int.tryParse(m['engine_cc'].toString()) : null,
      exteriorColor: m['exterior_color']?.toString(),
      interiorColor: m['interior_color']?.toString(),
      bodyType: m['body_type']?.toString(),
      cityAr: (m['city_ar'] ?? 'الرياض').toString(),
      cityEn: (m['city_en'] ?? 'Riyadh').toString(),
      vin: m['vin']?.toString(),
      descriptionAr: m['description_ar']?.toString(),
      descriptionEn: m['description_en']?.toString(),
      photos: parseList(m['photos']),
      options: parseList(m['options']),
      isFeatured: m['is_featured'] == true,
      createdAt: DateTime.tryParse((m['created_at'] ?? '').toString()) ?? DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [id, titleAr, priceSar, availability, condition, isFeatured];
}

class OrderRecord extends Equatable {
  final String id;
  final String userId;
  final String externalCarId;
  final String provider;
  final String carTitle;
  final String brand;
  final String model;
  final int? year;
  final int? priceKrw;
  final double? priceSar;
  final double? estimatedLandedSar;
  final double? quotedPriceSar;
  final String? listingUrl;
  final String? thumbnailUrl;
  final String? customerNote;
  final String? customerPhone;
  final String deliveryCity;
  final String status;
  final String? adminNote;
  final String? assignedStaffId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const OrderRecord({
    required this.id,
    required this.userId,
    required this.externalCarId,
    required this.provider,
    required this.carTitle,
    required this.brand,
    required this.model,
    this.year,
    this.priceKrw,
    this.priceSar,
    this.estimatedLandedSar,
    this.quotedPriceSar,
    this.listingUrl,
    this.thumbnailUrl,
    this.customerNote,
    this.customerPhone,
    required this.deliveryCity,
    required this.status,
    this.adminNote,
    this.assignedStaffId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory OrderRecord.fromMap(Map<String, dynamic> m) {
    return OrderRecord(
      id: (m['id'] ?? '').toString(),
      userId: (m['user_id'] ?? '').toString(),
      externalCarId: (m['external_car_id'] ?? '').toString(),
      provider: (m['provider'] ?? 'EncarApi').toString(),
      carTitle: (m['car_title'] ?? '').toString(),
      brand: (m['brand'] ?? '').toString(),
      model: (m['model'] ?? '').toString(),
      year: m['year'] != null ? int.tryParse(m['year'].toString()) : null,
      priceKrw: m['price_krw'] != null ? int.tryParse(m['price_krw'].toString()) : null,
      priceSar: m['price_sar'] != null ? double.tryParse(m['price_sar'].toString()) : null,
      estimatedLandedSar: m['estimated_landed_sar'] != null
          ? double.tryParse(m['estimated_landed_sar'].toString())
          : null,
      quotedPriceSar:
          m['quoted_price_sar'] != null ? double.tryParse(m['quoted_price_sar'].toString()) : null,
      listingUrl: m['listing_url']?.toString(),
      thumbnailUrl: m['thumbnail_url']?.toString(),
      customerNote: m['customer_note']?.toString(),
      customerPhone: m['customer_phone']?.toString(),
      deliveryCity: (m['delivery_city'] ?? 'الرياض').toString(),
      status: (m['status'] ?? 'new').toString(),
      adminNote: m['admin_note']?.toString(),
      assignedStaffId: m['assigned_staff_id']?.toString(),
      createdAt: DateTime.tryParse((m['created_at'] ?? '').toString()) ?? DateTime.now(),
      updatedAt: DateTime.tryParse((m['updated_at'] ?? '').toString()) ?? DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [id, status, quotedPriceSar, adminNote, assignedStaffId, updatedAt];
}

class OrderTrackingStep extends Equatable {
  final String id;
  final String carRequestId;
  final String stage;
  final String note;
  final String? documentTitle;
  final String? documentUrl;
  final String updatedByName;
  final DateTime createdAt;

  const OrderTrackingStep({
    required this.id,
    required this.carRequestId,
    required this.stage,
    required this.note,
    this.documentTitle,
    this.documentUrl,
    required this.updatedByName,
    required this.createdAt,
  });

  factory OrderTrackingStep.fromMap(Map<String, dynamic> m) {
    return OrderTrackingStep(
      id: (m['id'] ?? '').toString(),
      carRequestId: (m['car_request_id'] ?? '').toString(),
      stage: (m['stage'] ?? 'new').toString(),
      note: (m['note'] ?? '').toString(),
      documentTitle: m['document_title']?.toString(),
      documentUrl: m['document_url']?.toString(),
      updatedByName: (m['updated_by_name'] ?? '').toString(),
      createdAt: DateTime.tryParse((m['created_at'] ?? '').toString()) ?? DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [id, stage, note, documentUrl, createdAt];
}

class DashboardStats extends Equatable {
  final int totalUsers;
  final int curatedCars;
  final int showroomCars;
  final int totalFavorites;
  final int savedSearches;
  final int totalOrders;
  final int newOrders;
  final int activeChats;
  final int requestsToday;
  final int? remainingQuota;

  const DashboardStats({
    required this.totalUsers,
    required this.curatedCars,
    required this.showroomCars,
    required this.totalFavorites,
    required this.savedSearches,
    required this.totalOrders,
    required this.newOrders,
    required this.activeChats,
    required this.requestsToday,
    this.remainingQuota,
  });

  @override
  List<Object?> get props => [
        totalUsers,
        curatedCars,
        showroomCars,
        totalFavorites,
        savedSearches,
        totalOrders,
        newOrders,
        activeChats,
        requestsToday,
        remainingQuota,
      ];
}
