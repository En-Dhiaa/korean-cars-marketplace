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
    return u != null;
  }

  Future<bool> loginWithGoogle() async {
    emit(AuthState(loading: true, user: state.user));
    final (u, err) = await _repo.signInWithGoogle();
    if (err != null) {
      emit(AuthState(user: state.user, error: err.message));
      return false;
    }
    if (u == null) {
      // User dismissed Google account picker — restore calm idle state with zero error
      emit(AuthState(user: state.user));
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
      if (err.code == 'EMAIL_CONFIRMATION_REQUIRED') {
        emit(AuthState(info: err.message));
        return false;
      }
      emit(AuthState(error: err.message));
      return false;
    }
    emit(AuthState(user: u));
    return u != null;
  }

  Future<void> forgotPassword(String email) async {
    emit(const AuthState(loading: true));
    final (msg, err) = await _repo.forgotPassword(email);
    if (err != null) {
      emit(AuthState(error: err.message));
    } else {
      emit(AuthState(info: msg));
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    required String phoneNumber,
    required String preferredLanguage,
  }) async {
    emit(AuthState(loading: true, user: state.user));
    final (u, err) = await _repo.updateProfile(
      fullName: fullName,
      phoneNumber: phoneNumber,
      preferredLanguage: preferredLanguage,
    );
    if (err != null) {
      emit(AuthState(user: state.user, error: err.message));
      return false;
    }
    emit(AuthState(user: u, info: 'Profile saved'));
    return true;
  }

  Future<bool> changePassword(String newPassword) async {
    emit(AuthState(loading: true, user: state.user));
    final err = await _repo.changePassword(newPassword);
    if (err != null) {
      emit(AuthState(user: state.user, error: err.message));
      return false;
    }
    emit(AuthState(user: state.user, info: 'Password updated'));
    return true;
  }

  Future<bool> deleteAccount() async {
    emit(AuthState(loading: true, user: state.user));
    final err = await _repo.deleteAccount();
    if (err != null) {
      emit(AuthState(user: state.user, error: err.message));
      return false;
    }
    emit(const AuthState());
    return true;
  }

  Future<void> logout() async {
    await _repo.logout();
    emit(const AuthState());
  }
}
