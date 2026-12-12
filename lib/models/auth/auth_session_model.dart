import 'package:dockrent_app/models/auth/user_model.dart';

class AuthSessionModel {
  final String token;
  final String tokenType;
  final UserModel user;

  const AuthSessionModel({
    required this.token,
    required this.tokenType,
    required this.user,
  });

  factory AuthSessionModel.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'] as Map<String, dynamic>? ?? const {};

    return AuthSessionModel(
      token: (json['token'] as String?) ?? '',
      tokenType: (json['token_type'] as String?) ?? 'Bearer',
      user: UserModel.fromJson(userJson),
    );
  }
}
