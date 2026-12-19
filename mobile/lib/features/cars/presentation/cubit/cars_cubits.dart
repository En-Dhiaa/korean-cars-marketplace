import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/failures.dart';
import '../../data/cars_repository.dart';
import '../../domain/entities/car_entity.dart';

// ─── Home Cubit ───────────────────────────────────────────────────────────────
class HomeState extends Equatable {
  final bool loading;
  final HomeFeed? feed;
  final AppFailure? failure;
  const HomeState({this.loading = false, this.feed, this.failure});
  @override
  List<Object?> get props => [loading, feed, failure];
}

class HomeCubit extends Cubit<HomeState> {
  final CarsRepository _repo;
  HomeCubit(this._repo) : super(const HomeState());

  Future<void> load(String lang) async {
    emit(const HomeState(loading: true));
    final (feed, err) = await _repo.getHomeFeed(lang);
    emit(HomeState(feed: feed, failure: err));
  }
}

// ─── Cars Listing Cubit (with Pagination / Infinite Scroll) ───────────────────
class CarsListState extends Equatable {
  final bool loading;
  final bool loadingMore;
  final List<CarSummary> cars;
  final int total;
  final int page;
  final bool hasMore;
  final CarFilter filter;
  final AppFailure? failure;
  final bool fromCache;
  final bool isStale;
  final String? lastUpdatedAt;
  final String? notice;

  const CarsListState({
    this.loading = false,
    this.loadingMore = false,
    this.cars = const [],
    this.total = 0,
    this.page = 0,
    this.hasMore = false,
    this.filter = const CarFilter(),
    this.failure,
    this.fromCache = false,
    this.isStale = false,
    this.lastUpdatedAt,
    this.notice,
  });

  @override
  List<Object?> get props => [loading, loadingMore, cars, total, page, hasMore, filter, failure, fromCache, isStale];
}

class CarsListCubit extends Cubit<CarsListState> {
  final CarsRepository _repo;
  static const int _pageSize = 24;

  CarsListCubit(this._repo) : super(const CarsListState());

  Future<void> search(CarFilter filter, {String lang = 'ar'}) async {
    emit(CarsListState(loading: true, filter: filter));
    final (res, err) = await _repo.searchCars(filter, page: 0, count: _pageSize, lang: lang);
    if (err != null || res == null) {
      emit(CarsListState(filter: filter, failure: err));
      return;
    }
    emit(CarsListState(
      cars: res.results,
      total: res.total,
      page: 0,
      hasMore: res.results.length < res.total && res.results.length >= _pageSize,
      filter: filter,
      fromCache: res.fromCache,
      isStale: res.isStale,
      lastUpdatedAt: res.lastUpdatedAt,
      notice: res.notice,
    ));
  }

  Future<void> loadMore({String lang = 'ar'}) async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    emit(CarsListState(
      loadingMore: true,
      cars: state.cars,
      total: state.total,
      page: state.page,
      hasMore: state.hasMore,
      filter: state.filter,
      fromCache: state.fromCache,
      isStale: state.isStale,
      lastUpdatedAt: state.lastUpdatedAt,
    ));
    final nextPage = state.page + 1;
    final (res, err) = await _repo.searchCars(state.filter, page: nextPage, count: _pageSize, lang: lang);
    if (err != null || res == null) {
      emit(CarsListState(
        cars: state.cars,
        total: state.total,
        page: state.page,
        hasMore: false,
        filter: state.filter,
        notice: err?.message,
      ));
      return;
    }
    final combined = [...state.cars, ...res.results];
    emit(CarsListState(
      cars: combined,
      total: res.total,
      page: nextPage,
      hasMore: combined.length < res.total && res.results.isNotEmpty,
      filter: state.filter,
      fromCache: res.fromCache,
      isStale: res.isStale,
      lastUpdatedAt: res.lastUpdatedAt,
    ));
  }
}

// ─── Car Details Cubit ────────────────────────────────────────────────────────
class CarDetailsState extends Equatable {
  final bool loading;
  final CarDetail? car;
  final AppFailure? failure;
  const CarDetailsState({this.loading = false, this.car, this.failure});
  @override
  List<Object?> get props => [loading, car, failure];
}

class CarDetailsCubit extends Cubit<CarDetailsState> {
  final CarsRepository _repo;
  CarDetailsCubit(this._repo) : super(const CarDetailsState());

  Future<void> load(String id, {String lang = 'ar'}) async {
    emit(const CarDetailsState(loading: true));
    final (car, err) = await _repo.getCarDetails(id, lang: lang);
    emit(CarDetailsState(car: car, failure: err));
  }
}
