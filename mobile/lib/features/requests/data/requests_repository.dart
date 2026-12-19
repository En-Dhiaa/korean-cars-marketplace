import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/api_client.dart';
import '../../cars/domain/entities/car_entity.dart';

class CarOrderEntity extends Equatable {
  final String id;
  final String externalCarId;
  final String carTitle;
  final String brand;
  final String model;
  final int? year;
  final int? priceKrw;
  final String? thumbnailUrl;
  final String? deliveryCity;
  final String? customerNote;
  final String statusName;
  final String? adminNote;
  final double? quotedPriceUsd;
  final String createdAt;

  const CarOrderEntity({
    required this.id,
    required this.externalCarId,
    required this.carTitle,
    required this.brand,
    required this.model,
    this.year,
    this.priceKrw,
    this.thumbnailUrl,
    this.deliveryCity,
    this.customerNote,
    required this.statusName,
    this.adminNote,
    this.quotedPriceUsd,
    required this.createdAt,
  });

  factory CarOrderEntity.fromJson(Map<String, dynamic> j) => CarOrderEntity(
        id: (j['id'] ?? '').toString(),
        externalCarId: (j['externalCarId'] ?? '').toString(),
        carTitle: (j['carTitle'] ?? '').toString(),
        brand: (j['brand'] ?? '').toString(),
        model: (j['model'] ?? '').toString(),
        year: (j['year'] as num?)?.toInt(),
        priceKrw: (j['priceKrw'] as num?)?.toInt(),
        thumbnailUrl: j['thumbnailUrl']?.toString(),
        deliveryCity: j['deliveryCity']?.toString(),
        customerNote: j['customerNote']?.toString(),
        statusName: (j['statusName'] ?? 'New').toString(),
        adminNote: j['adminNote']?.toString(),
        quotedPriceUsd: (j['quotedPriceUsd'] as num?)?.toDouble(),
        createdAt: (j['createdAt'] ?? '').toString(),
      );

  @override
  List<Object?> get props => [id, statusName, adminNote, quotedPriceUsd];
}

class RequestsRepository {
  final ApiClient _api;
  RequestsRepository(this._api);

  Future<(List<CarOrderEntity>, AppFailure?)> myRequests() async {
    try {
      final res = await _api.dio.get('/api/requests/mine');
      final list = (res.data['data'] as List? ?? const [])
          .map((e) => CarOrderEntity.fromJson(Map<String, dynamic>.from(e as Map)))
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
    try {
      final res = await _api.dio.post('/api/requests', data: {
        'externalCarId': car.id,
        'provider': car.provider,
        'carTitle': car.title,
        'brand': car.brand,
        'model': car.model,
        'year': car.year,
        'priceKrw': car.priceKrw,
        'priceEur': car.priceEur,
        'listingUrl': car.listingUrl,
        'thumbnailUrl': car.thumbnailUrl,
        'customerNote': note,
        'customerPhone': phone,
        'deliveryCity': city,
      });
      return (CarOrderEntity.fromJson(Map<String, dynamic>.from(res.data['data'] as Map)), null);
    } catch (e) {
      return (null, _api.mapError(e));
    }
  }
}
