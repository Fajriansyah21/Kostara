import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/app_config.dart';
import '../models/auth_models.dart';
import 'auth_repository.dart';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository({String? baseUrl, http.Client? client})
    : baseUrl = (baseUrl ?? defaultApiBaseUrl).replaceFirst(RegExp(r'/$'), ''),
      _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'email': email.trim(), 'password': password}),
    );
    return _sessionFromResponse(response);
  }

  @override
  Future<OtpRequest> requestOtp({required String noHp}) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/api/auth/otp/request'),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'no_hp': noHp.trim()}),
    );
    final body = _decodeResponse(response);
    try {
      return OtpRequest.fromJson(body);
    } on FormatException catch (error) {
      throw ApiException(error.message, statusCode: response.statusCode);
    }
  }

  @override
  Future<AuthSession> verifyOtp({
    required String noHp,
    required String code,
  }) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/api/auth/otp/verify'),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'no_hp': noHp.trim(), 'kode_otp': code}),
    );
    return _sessionFromResponse(response);
  }

  @override
  Future<AuthUser> profile(String token) async {
    final response = await _client.get(
      Uri.parse('$baseUrl/api/profil'),
      headers: _authHeaders(token),
    );
    final body = _decodeResponse(response);
    final data = body['data'];
    if (data is! Map || data['user'] is! Map) {
      throw const ApiException('Respons profil tidak valid.');
    }
    return AuthUser.fromJson(Map<String, dynamic>.from(data['user'] as Map));
  }

  @override
  Future<void> logout(String token) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/api/auth/logout'),
      headers: _authHeaders(token),
    );
    _decodeResponse(response);
  }

  Map<String, String> _authHeaders(String token) => {
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
  };

  AuthSession _sessionFromResponse(http.Response response) {
    final body = _decodeResponse(response);
    try {
      return AuthSession.fromLogin(body);
    } on FormatException catch (error) {
      throw ApiException(error.message, statusCode: response.statusCode);
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      body = decoded is Map
          ? Map<String, dynamic>.from(decoded)
          : <String, dynamic>{};
    } catch (_) {
      body = <String, dynamic>{};
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        (body['message'] as String?) ?? 'Permintaan ke server gagal.',
        statusCode: response.statusCode,
      );
    }
    return body;
  }
}
