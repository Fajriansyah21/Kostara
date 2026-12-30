import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kostara_penyewa/Aplikasi/Login.dart';
import 'package:kostara_penyewa/Aplikasi/Verifikasi_Otp.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('autofills simulation code and verifies session into HomePage', (
    tester,
  ) async {
    final store = MemorySessionStore();
    final requests = <String>[];
    final client = MockClient((request) async {
      requests.add('${request.method} ${request.url.path}');
      if (request.url.path == '/api/auth/otp/request') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'no_hp': '6281234567890',
              'expired_in_seconds': 300,
              'mode': 'simulasi',
              'otp_debug': '482910',
            },
          }),
          200,
        );
      }
      if (request.url.path == '/api/auth/otp/verify') {
        expect(jsonDecode(request.body), {
          'no_hp': '6281234567890',
          'kode_otp': '482910',
        });
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'token': 'otp-tok-1',
              'token_type': 'Bearer',
              'user': {
                'id': 21,
                'nama_lengkap': 'Sari Penghuni',
                'no_hp': '6281234567890',
                'role': 'penyewa',
              },
            },
          }),
          200,
        );
      }
      if (request.url.path == '/api/profil') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'user': {
                'id': 21,
                'nama_lengkap': 'Sari Penghuni',
                'no_hp': '6281234567890',
                'role': 'penyewa',
              },
              'verifikasi': null,
            },
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      KostaraPenyewaApp(
        authRepository: ApiAuthRepository(
          baseUrl: 'http://localhost:8000',
          client: client,
        ),
        sessionStore: store,
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(0), '081234567890');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
    final otpButton = find.widgetWithText(
      OutlinedButton,
      'Masuk dengan OTP WhatsApp',
    );
    await tester.ensureVisible(otpButton);
    await tester.tap(otpButton);
    await tester.pumpAndSettle();

    expect(find.text('Halo, Sari Penghuni'), findsOneWidget);
    expect(store.session?.token, 'otp-tok-1');
    expect(requests, [
      'POST /api/auth/otp/request',
      'POST /api/auth/otp/verify',
      'GET /api/profil',
    ]);
  });

  testWidgets('shows error when OTP code is invalid or expired', (
    tester,
  ) async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/auth/otp/verify') {
        return http.Response(
          jsonEncode({
            'status': 'error',
            'message': 'Kode OTP tidak valid atau sudah kedaluwarsa.',
          }),
          401,
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      KostaraPenyewaApp(
        home: VerifikasiOtpPage(
          phone: '6281234567890',
          otpRequest: const OtpRequest(
            phone: '6281234567890',
            expiredInSeconds: 300,
          ),
          authRepository: ApiAuthRepository(
            baseUrl: 'http://localhost:8000',
            client: client,
          ),
          autoVerify: false,
        ),
      ),
    );

    final otpField = find.byKey(const ValueKey('otp-input'));
    await tester.ensureVisible(otpField);
    await tester.tap(otpField);
    await tester.showKeyboard(otpField);
    tester.testTextInput.enterText('111111');
    await tester.pump();
    expect(tester.widget<TextField>(otpField).controller!.text, '111111');
    final verifyButton = find.widgetWithText(
      FilledButton,
      'Verifikasi & Lanjut',
    );
    await tester.ensureVisible(verifyButton);
    await tester.tap(verifyButton);
    await tester.pumpAndSettle();

    expect(find.text('Kode OTP salah atau sudah kedaluwarsa.'), findsOneWidget);
  });

  testWidgets(
    'enables resend button after 60s countdown and requests new OTP',
    (tester) async {
      var resendCount = 0;
      final client = MockClient((request) async {
        if (request.url.path == '/api/auth/otp/request') {
          resendCount++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'no_hp': '6281234567890',
                'expired_in_seconds': 300,
                'mode': 'whatsapp',
              },
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      await tester.pumpWidget(
        KostaraPenyewaApp(
          home: VerifikasiOtpPage(
            phone: '6281234567890',
            otpRequest: const OtpRequest(
              phone: '6281234567890',
              expiredInSeconds: 300,
            ),
            authRepository: ApiAuthRepository(
              baseUrl: 'http://localhost:8000',
              client: client,
            ),
            autoVerify: false,
          ),
        ),
      );

      expect(find.text('Kirim ulang kode dalam 60s'), findsOneWidget);
      await tester.pump(const Duration(seconds: 60));
      await tester.pumpAndSettle();

      final resendButton = find.widgetWithText(TextButton, 'Kirim Ulang OTP');
      expect(resendButton, findsOneWidget);
      await tester.ensureVisible(resendButton);
      await tester.tap(resendButton);
      await tester.pumpAndSettle();

      expect(resendCount, 1);
      expect(
        find.text('Kode OTP baru telah dikirim ke WhatsApp Anda.'),
        findsOneWidget,
      );
      expect(find.text('Kirim ulang kode dalam 60s'), findsOneWidget);
    },
  );
}
