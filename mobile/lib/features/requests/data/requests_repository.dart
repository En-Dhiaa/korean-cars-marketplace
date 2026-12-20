import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/api_client.dart';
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

  factory CarOrderEntity.fromSupabase(
    Map<String, dynamic> j, {
    List<OrderTimelineEvent> events = const [],
  }) =>
      CarOrderEntity(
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
        trackingEvents: events,
      );

  @override
  List<Object?> get props => [
        id,
        statusName,
        adminNote,
        quotedPriceSar,
        trackingEvents.length,
      ];
}

class RequestsRepository {
  final ApiClient _api;
  RequestsRepository(this._api);

  Future<(List<CarOrderEntity>, AppFailure?)> myRequests() async {
    final uid = _api.isInitialized ? _api.client.auth.currentUser?.id : null;
    if (uid == null) return (<CarOrderEntity>[], null);

    try {
      final rows = await _api.client
          .from('car_requests')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: false);

      final ids = rows.map((r) => r['id'].toString()).toList();
      final eventsByOrder = <String, List<OrderTimelineEvent>>{};
      if (ids.isNotEmpty) {
        final evRows = await _api.client
            .from('order_tracking_events')
            .select()
            .inFilter('car_request_id', ids)
            .order('created_at', ascending: true);
        for (final ev in evRows) {
          final oid = ev['car_request_id'].toString();
          eventsByOrder.putIfAbsent(oid, () => []).add(OrderTimelineEvent.fromMap(ev));
        }
      }

      final list = rows
          .map<CarOrderEntity>(
            (r) => CarOrderEntity.fromSupabase(
              r,
              events: eventsByOrder[r['id'].toString()] ?? const [],
            ),
          )
          .toList();
      return (list, null);
    } catch (e) {
      return (<CarOrderEntity>[], _api.mapError(e));
    }
  }

  Future<(CarOrderEntity?, AppFailure?)> createRequest({
    required CarSummary car,
    String? note,
    String? phone,
    String? city,
  }) async {
    final uid = _api.isInitialized ? _api.client.auth.currentUser?.id : null;
    if (uid == null) {
      return (null, const AppFailure(code: 'UNAUTHORIZED', message: 'Sign in required'));
    }

    try {
      final inserted = await _api.client
          .from('car_requests')
          .insert({
            'user_id': uid,
            'external_car_id': car.id,
            'provider': car.provider == 'LocalShowroom' ? 'LocalShowroom' : 'EncarApi',
            'car_title': car.title,
            'brand': car.brand,
            'model': car.model,
            'year': car.year,
            'price_krw': car.priceKrw,
            'price_sar': car.priceSar,
            'estimated_landed_sar': car.estimatedLandedSar,
            'listing_url': car.listingUrl,
            'thumbnail_url': car.thumbnailUrl,
            'customer_note': note,
            'customer_phone': phone,
            'delivery_city': (city == null || city.trim().isEmpty) ? 'الرياض' : city.trim(),
            'status': 'new',
          })
          .select()
          .single();
      return (CarOrderEntity.fromSupabase(inserted), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }

  Future<AppFailure?> approveQuote(String requestId, {String note = ''}) async {
    try {
      await _api.client.rpc(
        'approve_order_quote',
        params: {'p_request_id': requestId, 'p_note': note},
      );
      return null;
    } catch (e) {
      return _api.mapError(e);
    }
  }
}
