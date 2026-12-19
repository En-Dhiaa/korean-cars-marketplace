import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/auth_repository.dart';
import '../../domain/entities/user_entity.dart';

class AuthState extends Equatable {
  final bool loading;
  final UserEntity? user;
  final String? error;
  final String? info;

  const AuthState({this.loading = false, this.user, this.error, this.info});
  bool get isAuthenticated => user != null;

  @override
  List<Object?> get props => [loading, user, error, info];
}

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository _repo;
  AuthCubit(this._repo) : super(const AuthState());

  Future<void> checkSession() async {
    emit(const AuthState(loading: true));
    final u = await _repo.restoreSession();
    emit(AuthState(user: u));
  }

  Future<bool> login(String email, String password) async {
    emit(const AuthState(loading: true));
    final (u, err) = await _repo.login(email, password);
    if (err != null) {
      emit(AuthState(error: err.message));
      return false;
    }
    emit(AuthState(user: u));
    return true;
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,
    required String lang,
  }) async {
    emit(const AuthState(loading: true));
    final (u, err) = await _repo.register(
      fullName: fullName,
      email: email,
      phoneNumber: phoneNumber,
      password: password,
      lang: lang,
    );
    if (err != null) {
      emit(AuthState(error: err.message));
      return false;
    }
    emit(AuthState(user: u));
    return true;
  }

  Future<void> forgotPassword(String email) async {
    emit(const AuthState(loading: true));
    final (msg, err) = await _repo.forgotPassword(email);
    if (err != null) emit(AuthState(error: err.message));
    else emit(AuthState(info: msg));
  }

  Future<void> logout() async {
    await _repo.logout();
    emit(const AuthState());
  }
}
