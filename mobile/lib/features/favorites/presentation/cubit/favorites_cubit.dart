import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../cars/domain/entities/car_entity.dart';
import '../../data/favorites_repository.dart';

class FavoritesState extends Equatable {
  final bool loading;
  final List<CarSummary> items;
  final String? error;

  const FavoritesState({this.loading = false, this.items = const [], this.error});
  bool isFavorite(String id) => items.any((e) => e.id == id);

  @override
  List<Object?> get props => [loading, items, error];
}

class FavoritesCubit extends Cubit<FavoritesState> {
  final FavoritesRepository _repo;
  FavoritesCubit(this._repo) : super(const FavoritesState());

  Future<void> load() async {
    emit(FavoritesState(loading: true, items: state.items));
    final (list, err) = await _repo.list();
    if (err != null) emit(FavoritesState(items: state.items, error: err.message));
    else emit(FavoritesState(items: list));
  }

  Future<bool> toggle(CarSummary car) async {
    final exists = state.isFavorite(car.id);
    if (exists) {
      final err = await _repo.remove(car.id, car.provider);
      if (err != null) return false;
      emit(FavoritesState(items: state.items.where((c) => c.id != car.id).toList()));
    } else {
      final err = await _repo.add(car);
      if (err != null) return false;
      emit(FavoritesState(items: [car, ...state.items]));
    }
    return true;
  }

  void clear() => emit(const FavoritesState());
}
