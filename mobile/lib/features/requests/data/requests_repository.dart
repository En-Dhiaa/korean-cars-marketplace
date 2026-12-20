import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../cars/domain/entities/car_entity.dart';

class OrderTimelineEvent extends Equatable {
  final String id;
  final String stage;
  final String note;
  final String? documentTitle;
  final String? documentUrl;
  final String updatedByName;
  final String createdAt;

  const OrderTimelineEvent({
    required this.id,
    required this.stage,
    required this.note,
    this.documentTitle,
    this.documentUrl,
    required this.updatedByName,
    required this.createdAt,
  });

  factory OrderTimelineEvent.fromMap(Map<String, dynamic> m) => OrderTimelineEvent(
        id: (m['id'] ?? '').toString(),
        stage: (m['stage'] ?? 'new').toString(),
        note: (m['note'] ?? '').toString(),
        documentTitle: m['document_title']?.toString(),
        documentUrl: m['document_url']?.toString(),
        updatedByName: (m['updated_by_name'] ?? '').toString(),
        createdAt: (m['created_at'] ?? '').toString(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'stage': stage,
        'note': note,
        'document_title': documentTitle,
        'document_url': documentUrl,
        'updated_by_name': updatedByName,
        'created_at': createdAt,
      };

  @override
  List<Object?> get props => [id, stage, note, documentUrl, createdAt];
}

class CarOrderEntity extends Equatable {
  final String id;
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
  final String? thumbnailUrl;
  final String deliveryCity;
  final String? customerNote;
  final String statusName;
  final String? adminNote;
  final String createdAt;
  final List<OrderTimelineEvent> trackingEvents;

  const CarOrderEntity({
    required this.id,
    required this.externalCarId,
    this.provider = 'EncarApi',
    required this.carTitle,
    required this.brand,
    required this.model,
    this.year,
    this.priceKrw,
    this.priceSar,
    this.estimatedLandedSar,
    this.quotedPriceSar,
    this.thumbnailUrl,
    required this.deliveryCity,
    this.customerNote,
    required this.statusName,
    this.adminNote,
    required this.createdAt,
    this.trackingEvents = const [],
  });

  factory CarOrderEntity.fromMap(Map<String, dynamic> j) => CarOrderEntity(
        id: (j['id'] ?? '').toString(),
        externalCarId: (j['external_car_id'] ?? '').toString(),
        provider: (j['provider'] ?? 'EncarApi').toString(),
        carTitle: (j['car_title'] ?? '').toString(),
        brand: (j['brand'] ?? '').toString(),
        model: (j['model'] ?? '').toString(),
        year: (j['year'] as num?)?.toInt(),
        priceKrw: (j['price_krw'] as num?)?.toInt(),
        priceSar: (j['price_sar'] as num?)?.toDouble(),
        estimatedLandedSar: (j['estimated_landed_sar'] as num?)?.toDouble(),
        quotedPriceSar: (j['quoted_price_sar'] as num?)?.toDouble(),
        thumbnailUrl: j['thumbnail_url']?.toString(),
        deliveryCity: (j['delivery_city'] ?? 'الرياض').toString(),
        customerNote: j['customer_note']?.toString(),
        statusName: (j['status'] ?? 'new').toString(),
        adminNote: j['admin_note']?.toString(),
        createdAt: (j['created_at'] ?? '').toString(),
        trackingEvents: (j['tracking_events'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => OrderTimelineEvent.fromMap(Map<String, dynamic>.from(e)))
            .toList(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'external_car_id': externalCarId,
        'provider': provider,
        'car_title': carTitle,
        'brand': brand,
        'model': model,
        'year': year,
        'price_krw': priceKrw,
        'price_sar': priceSar,
        'estimated_landed_sar': estimatedLandedSar,
        'quoted_price_sar': quotedPriceSar,
        'thumbnail_url': thumbnailUrl,
        'delivery_city': deliveryCity,
        'customer_note': customerNote,
        'status': statusName,
        'admin_note': adminNote,
        'created_at': createdAt,
        'tracking_events': trackingEvents.map((e) => e.toMap()).toList(),
      };

  @override
  List<Object?> get props => [id, statusName, adminNote, quotedPriceSar, trackingEvents.length];
}

/// Offline-first local import requests saved directly on the phone (works without Supabase).
class RequestsRepository {
  final SecureStorageService _storage;
  RequestsRepository(this._storage);

  Future<(List<CarOrderEntity>, AppFailure?)> myRequests() async {
    final rows = _storage.loadOrdersJson();
    return (rows.map(CarOrderEntity.fromMap).toList(), null);
  }

  Future<(CarOrderEntity?, AppFailure?)> createRequest({
    required CarSummary car,
    String? note,
    String? phone,
    String? city,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final order = CarOrderEntity(
      id: 'ord_${DateTime.now().millisecondsSinceEpoch}',
      externalCarId: car.id,
      provider: car.provider,
      carTitle: car.localizedTitle(true),
      brand: car.brand,
      model: car.model,
      year: car.year,
      priceKrw: car.priceKrw,
      priceSar: car.priceSar,
      estimatedLandedSar: car.estimatedLandedSar,
      thumbnailUrl: car.thumbnailUrl,
      deliveryCity: (city == null || city.trim().isEmpty) ? 'الرياض' : city.trim(),
      customerNote: note,
      statusName: 'new',
      createdAt: nowIso,
      trackingEvents: [
        OrderTimelineEvent(
          id: 'ev_${DateTime.now().millisecondsSinceEpoch}',
          stage: 'new',
          note: (note == null || note.trim().isEmpty)
              ? 'تم حفظ طلب الاستيراد على الهاتف — أرسله عبر واتساب لتأكيد السعر.'
              : note.trim(),
          updatedByName: 'محلياً على الجهاز',
          createdAt: nowIso,
        ),
      ],
    );

    final rows = _storage.loadOrdersJson();
    rows.insert(0, order.toMap());
    await _storage.saveOrdersJson(rows);
    return (order, null);
  }

  Future<AppFailure?> approveQuote(String requestId, {String note = ''}) async => null;
}
