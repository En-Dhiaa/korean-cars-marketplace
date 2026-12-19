import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String id;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String role;
  final String preferredLanguage;

  const UserEntity({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.role,
    required this.preferredLanguage,
  });

  factory UserEntity.fromJson(Map<String, dynamic> j) => UserEntity(
        id: (j['id'] ?? '').toString(),
        fullName: (j['fullName'] ?? '').toString(),
        email: (j['email'] ?? '').toString(),
        phoneNumber: (j['phoneNumber'] ?? '').toString(),
        role: (j['role'] ?? 'Customer').toString(),
        preferredLanguage: (j['preferredLanguage'] ?? 'ar').toString(),
      );

  @override
  List<Object?> get props => [id, fullName, email, phoneNumber, role, preferredLanguage];
}
