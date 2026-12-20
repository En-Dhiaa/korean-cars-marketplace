import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../cars/domain/entities/car_entity.dart';
import '../../data/requests_repository.dart';

class RequestsState extends Equatable {
  final bool loading;
  final bool submitting;
  final List<CarOrderEntity> items;
  final String? error;

  const RequestsState({
    this.loading = false,
    this.submitting = false,
    this.items = const [],
    this.error,
  });

  @override
  List<Object?> get props => [loading, submitting, items, error];
}

class RequestsCubit extends Cubit<RequestsState> {
  final RequestsRepository _repo;
  RequestsCubit(this._repo) : super(const RequestsState());

  Future<void> loadMine() async {
    emit(RequestsState(loading: true, items: state.items));
    final (list, err) = await _repo.myRequests();
    if (err != null) {
      emit(RequestsState(items: state.items, error: err.message));
    } else {
      emit(RequestsState(items: list));
    }
  }

  Future<(CarOrderEntity?, String?)> submit({
    required CarSummary car,
    String? note,
    String? phone,
    String? city,
  }) async {
    emit(RequestsState(submitting: true, items: state.items));
    final (order, err) = await _repo.createRequest(
      car: car,
      note: note,
      phone: phone,
      city: city,
    );
    if (err != null || order == null) {
      emit(RequestsState(items: state.items, error: err?.message));
      return (null, err?.message ?? 'Failed');
    }
    await loadMine();
    return (order, null);
  }

  Future<String?> approveOrderQuote(String requestId, {String note = ''}) async {
    emit(RequestsState(submitting: true, items: state.items));
    final err = await _repo.approveQuote(requestId, note: note);
    if (err != null) {
      emit(RequestsState(items: state.items, error: err.message));
      return err.message;
    }
    await loadMine();
    return null;
  }

  void clear() => emit(const RequestsState());
}
