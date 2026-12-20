import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../cars/domain/entities/car_entity.dart';

class CompareState extends Equatable {
  final List<CarSummary> cars;
  const CompareState({this.cars = const []});
  bool contains(String id) => cars.any((c) => c.id == id);
  @override
  List<Object?> get props => [cars];
}

class CompareCubit extends Cubit<CompareState> {
  final SecureStorageService? _storage;

  CompareCubit([this._storage]) : super(CompareState(cars: _restore(_storage)));

  static List<CarSummary> _restore(SecureStorageService? s) {
    if (s == null) return const [];
    return s.loadCompareJson().map(CarSummary.fromJson).toList();
  }

  void toggle(CarSummary car) {
    List<CarSummary> next;
    if (state.contains(car.id)) {
      next = state.cars.where((c) => c.id != car.id).toList();
    } else if (state.cars.length < 4) {
      next = [...state.cars, car];
    } else {
      return;
    }
    emit(CompareState(cars: next));
    _storage?.saveCompareJson(next.map((c) => c.toJson()).toList());
  }

  void remove(String id) {
    final next = state.cars.where((c) => c.id != id).toList();
    emit(CompareState(cars: next));
    _storage?.saveCompareJson(next.map((c) => c.toJson()).toList());
  }

  void clear() {
    emit(const CompareState());
    _storage?.saveCompareJson(const []);
  }
}
