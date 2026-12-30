import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.role,
    this.email,
    this.phone,
  });

  final int id;
  final String name;
  final String role;
  final String? email;
  final String? phone;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final name = (json['nama_lengkap'] as String?)?.trim();
    return AuthUser(
      id: json['id'] as int,
      name: name?.isNotEmpty == true ? name! : 'Penghuni',
      role: (json['role'] as String?) ?? 'penyewa',
      email: json['email'] as String?,
      phone: json['no_hp'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama_lengkap': name,
    'role': role,
    'email': email,
    'no_hp': phone,
  };
}

class AuthSession {
  const AuthSession({
    required this.token,
    required this.tokenType,
    required this.user,
  });

  final String token;
  final String tokenType;
  final AuthUser user;

  AuthSession copyWith({AuthUser? user}) {
    return AuthSession(
      token: token,
      tokenType: tokenType,
      user: user ?? this.user,
    );
  }

  factory AuthSession.fromLogin(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is! Map) throw const FormatException('Respons login tidak valid.');
    final json = Map<String, dynamic>.from(data);
    final user = json['user'];
    if (json['token'] is! String || user is! Map) {
      throw const FormatException('Respons login tidak valid.');
    }
    return AuthSession(
      token: json['token'] as String,
      tokenType: (json['token_type'] as String?) ?? 'Bearer',
      user: AuthUser.fromJson(Map<String, dynamic>.from(user)),
    );
  }
}

class OtpRequest {
  const OtpRequest({
    required this.phone,
    required this.expiredInSeconds,
    this.otpDebug,
  });

  final String phone;
  final int expiredInSeconds;
  final String? otpDebug;

  factory OtpRequest.fromJson(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is! Map) throw const FormatException('Respons OTP tidak valid.');
    final json = Map<String, dynamic>.from(data);
    if (json['no_hp'] is! String) {
      throw const FormatException('Respons OTP tidak valid.');
    }
    return OtpRequest(
      phone: json['no_hp'] as String,
      expiredInSeconds: json['expired_in_seconds'] is int
          ? json['expired_in_seconds'] as int
          : 300,
      otpDebug: json['otp_debug'] as String?,
    );
  }
}

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

abstract class SessionStore {
  Future<void> save(AuthSession session);
  Future<void> clear();
}

class MemorySessionStore implements SessionStore {
  AuthSession? session;

  @override
  Future<void> save(AuthSession value) async => session = value;

  @override
  Future<void> clear() async => session = null;
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'kostara_access_token';
  static const _tokenTypeKey = 'kostara_token_type';
  final FlutterSecureStorage _storage;

  @override
  Future<void> save(AuthSession session) async {
    await _storage.write(key: _tokenKey, value: session.token);
    await _storage.write(key: _tokenTypeKey, value: session.tokenType);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _tokenTypeKey);
  }
}
