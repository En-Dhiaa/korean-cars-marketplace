import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String id;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String? avatarUrl;
  final String? googleSubjectId;
  final String authProvider;
  final String role;
  final String preferredLanguage;

  const UserEntity({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    this.avatarUrl,
    this.googleSubjectId,
    this.authProvider = 'email',
    required this.role,
    required this.preferredLanguage,
  });

  bool get isStaffOrAdmin =>
      role.toLowerCase() == 'admin' || role.toLowerCase() == 'staff';

  factory UserEntity.fromSupabase({
    required Map<String, dynamic> profile,
    required String role,
  }) {
    return UserEntity(
      id: (profile['id'] ?? '').toString(),
      fullName: (profile['full_name'] ?? '').toString(),
      email: (profile['email'] ?? '').toString(),
      phoneNumber: (profile['phone_number'] ?? '').toString(),
      avatarUrl: profile['avatar_url']?.toString(),
      googleSubjectId: profile['google_subject_id']?.toString(),
      authProvider: (profile['auth_provider'] ?? 'email').toString(),
      role: role,
      preferredLanguage: (profile['preferred_language'] ?? 'ar').toString(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        fullName,
        email,
        phoneNumber,
        avatarUrl,
        authProvider,
        role,
        preferredLanguage,
      ];
}
