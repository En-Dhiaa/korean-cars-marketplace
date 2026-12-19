import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../cars/domain/entities/car_entity.dart';

class CompareState extends Equatable {
  final List<CarSummary> cars;
  const CompareState({this.cars = const []});
  bool contains(String id) => cars.any((c) => c.id == id);
  @override
  List<Object?> get props => [cars];
}

class CompareCubit extends Cubit<CompareState> {
  CompareCubit() : super(const CompareState());

  void toggle(CarSummary car) {
    if (state.contains(car.id)) {
      emit(CompareState(cars: state.cars.where((c) => c.id != car.id).toList()));
    } else if (state.cars.length < 4) {
      emit(CompareState(cars: [...state.cars, car]));
    }
  }

  void remove(String id) => emit(CompareState(cars: state.cars.where((c) => c.id != id).toList()));
  void clear() => emit(const CompareState());
}
