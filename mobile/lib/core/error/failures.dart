import 'package:equatable/equatable.dart';

class AppFailure extends Equatable {
  final String code;
  final String message;
  final int? statusCode;

  const AppFailure({
    required this.code,
    required this.message,
    this.statusCode,
  });

  bool get isApiKeyMissing => code == 'API_KEY_NOT_CONFIGURED';
  bool get isSoldOrRemoved => code == 'SOLD_OR_REMOVED';
  bool get isRateLimited => code == 'RATE_LIMITED' || statusCode == 429;
  bool get isNetworkError => code == 'NETWORK_ERROR';

  @override
  List<Object?> get props => [code, message, statusCode];
}
