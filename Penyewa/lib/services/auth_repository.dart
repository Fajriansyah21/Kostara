import '../models/auth_models.dart';

abstract class AuthRepository {
  Future<AuthSession> login({required String email, required String password});

  Future<OtpRequest> requestOtp({required String noHp});

  Future<AuthSession> verifyOtp({required String noHp, required String code});

  Future<AuthUser> profile(String token);

  Future<void> logout(String token);
}
