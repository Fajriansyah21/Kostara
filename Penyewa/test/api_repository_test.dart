import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kostara_penyewa/Aplikasi/Login.dart';

void main() {
  test('login sends credentials and parses Sanctum session', () async {
    late http.Request capturedRequest;
    final repository = ApiAuthRepository(
      baseUrl: 'http://localhost:8000',
      client: MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'token': 'plain-text-token',
              'token_type': 'Bearer',
              'user': {
                'id': 7,
                'nama_lengkap': 'Budi Kost',
                'email': 'budi@example.com',
                'role': 'penyewa',
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final session = await repository.login(
      email: 'budi@example.com',
      password: 'rahasia',
    );

    expect(
      capturedRequest.url.toString(),
      'http://localhost:8000/api/auth/login',
    );
    expect(
      capturedRequest.headers['content-type'],
      contains('application/json'),
    );
    expect(jsonDecode(capturedRequest.body), {
      'email': 'budi@example.com',
      'password': 'rahasia',
    });
    expect(session.token, 'plain-text-token');
    expect(session.user.name, 'Budi Kost');
    expect(session.user.role, 'penyewa');
  });

  test('profile sends bearer token and returns the tenant', () async {
    late http.Request capturedRequest;
    final repository = ApiAuthRepository(
      baseUrl: 'http://localhost:8000',
      client: MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'user': {
                'id': 7,
                'nama_lengkap': 'Budi Terbaru',
                'email': 'budi@example.com',
                'role': 'penyewa',
              },
              'verifikasi': null,
            },
          }),
          200,
        );
      }),
    );

    final user = await repository.profile('token-123');

    expect(capturedRequest.url.path, '/api/profil');
    expect(capturedRequest.headers['authorization'], 'Bearer token-123');
    expect(user.name, 'Budi Terbaru');
  });

  test(
    'requestOtp sends the WhatsApp number and parses delivery state',
    () async {
      late http.Request capturedRequest;
      final repository = ApiAuthRepository(
        baseUrl: 'http://localhost:8000',
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'message': 'Kode OTP telah diproses ke WhatsApp Anda.',
              'data': {
                'no_hp': '6281234567890',
                'expired_in_seconds': 300,
                'mode': 'simulasi',
                'otp_debug': '123456',
              },
            }),
            200,
          );
        }),
      );

      final result = await repository.requestOtp(noHp: '081234567890');

      expect(capturedRequest.url.path, '/api/auth/otp/request');
      expect(jsonDecode(capturedRequest.body), {'no_hp': '081234567890'});
      expect(result.phone, '6281234567890');
      expect(result.expiredInSeconds, 300);
      expect(result.otpDebug, '123456');
    },
  );

  test('verifyOtp sends the code and parses the tenant session', () async {
    late http.Request capturedRequest;
    final repository = ApiAuthRepository(
      baseUrl: 'http://localhost:8000',
      client: MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'token': 'otp-token',
              'token_type': 'Bearer',
              'user': {
                'id': 8,
                'nama_lengkap': 'Dina Penyewa',
                'no_hp': '6281234567890',
                'role': 'penyewa',
              },
            },
          }),
          200,
        );
      }),
    );

    final session = await repository.verifyOtp(
      noHp: '6281234567890',
      code: '123456',
    );

    expect(capturedRequest.url.path, '/api/auth/otp/verify');
    expect(jsonDecode(capturedRequest.body), {
      'no_hp': '6281234567890',
      'kode_otp': '123456',
    });
    expect(session.token, 'otp-token');
    expect(session.user.name, 'Dina Penyewa');
  });

  test('API errors expose the backend message', () async {
    final repository = ApiAuthRepository(
      baseUrl: 'http://localhost:8000',
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'status': 'error',
            'message': 'Email atau password salah.',
          }),
          401,
        );
      }),
    );

    expect(
      () => repository.login(email: 'wrong@example.com', password: 'wrong'),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 401)
            .having(
              (error) => error.message,
              'message',
              'Email atau password salah.',
            ),
      ),
    );
  });
}
