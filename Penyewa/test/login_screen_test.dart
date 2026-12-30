import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kostara_penyewa/Aplikasi/Login.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('login screen presents a clear tenant form', (tester) async {
    await tester.pumpWidget(const KostaraPenyewaApp());

    expect(find.text('KOSTARA'), findsOneWidget);
    expect(find.text('PENYEWA'), findsOneWidget);
    expect(find.text('Selamat datang,\nPenyewa Kostara'), findsOneWidget);
    expect(find.text('Masuk ke akun Anda'), findsOneWidget);
    expect(find.text('Email atau Nomor WhatsApp'), findsOneWidget);
    expect(find.text('Kata Sandi'), findsOneWidget);
    expect(find.text('Lupa sandi?'), findsOneWidget);
    expect(find.text('Masuk dengan OTP WhatsApp'), findsOneWidget);
    expect(find.text('Belum punya akun? '), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
    expect(
      find.text(
        'Dengan melanjutkan, Anda menyetujui Ketentuan Layanan Kostara.',
      ),
      findsOneWidget,
    );
    final emailField = tester.widget<TextField>(find.byType(TextField).at(0));
    final passwordField = tester.widget<TextField>(
      find.byType(TextField).at(1),
    );
    expect(emailField.controller!.text, isEmpty);
    expect(emailField.decoration?.hintText, 'nama@email.com atau 08xx');
    expect(emailField.decoration?.prefixIcon, isA<Icon>());
    expect(passwordField.controller!.text, isEmpty);
    expect(passwordField.decoration?.hintText, 'Masukkan kata sandi');
    expect(passwordField.decoration?.prefixIcon, isA<Icon>());
    expect(passwordField.decoration?.suffixIcon, isA<IconButton>());
    expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
  });

  testWidgets(
    'forgot password link is above and right aligned to password field',
    (tester) async {
      await tester.pumpWidget(const KostaraPenyewaApp());

      final passwordRect = tester.getRect(
        find.byKey(const ValueKey('password-field')),
      );
      final forgotRect = tester.getRect(
        find.byKey(const ValueKey('forgot-password')),
      );

      expect(forgotRect.bottom, lessThanOrEqualTo(passwordRect.top));
      expect((forgotRect.right - passwordRect.right).abs(), lessThan(1));
    },
  );

  testWidgets('submitting login calls API, saves token, and loads HomePage', (
    tester,
  ) async {
    final store = MemorySessionStore();
    final requests = <String>[];
    final client = MockClient((request) async {
      requests.add('${request.method} ${request.url.path}');
      if (request.url.path == '/api/auth/login') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'token': 'tok-abc',
              'token_type': 'Bearer',
              'user': {
                'id': 12,
                'nama_lengkap': 'Rina Sari',
                'email': 'rina@example.com',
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
                'id': 12,
                'nama_lengkap': 'Rina Sari',
                'email': 'rina@example.com',
                'role': 'penyewa',
              },
              'verifikasi': null,
            },
          }),
          200,
        );
      }
      if (request.url.path == '/api/auth/logout') {
        return http.Response(jsonEncode({'status': 'success'}), 200);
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

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'rina@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
    final submitButton = find.widgetWithText(FilledButton, 'Masuk');
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Halo, Rina Sari'), findsOneWidget);
    expect(store.session?.token, 'tok-abc');
    expect(requests, ['POST /api/auth/login', 'GET /api/profil']);

    final logoutButton = find.widgetWithText(FilledButton, 'Keluar');
    await tester.ensureVisible(logoutButton);
    await tester.tap(logoutButton);
    await tester.pumpAndSettle();

    expect(find.text('Email atau Nomor WhatsApp'), findsOneWidget);
    expect(store.session, isNull);
    expect(requests, [
      'POST /api/auth/login',
      'GET /api/profil',
      'POST /api/auth/logout',
    ]);
  });

  testWidgets('OTP button requests a code and opens verification page', (
    tester,
  ) async {
    final requests = <String>[];
    final client = MockClient((request) async {
      requests.add('${request.method} ${request.url.path}');
      if (request.url.path == '/api/auth/otp/request') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': 'Kode OTP telah diproses ke WhatsApp Anda.',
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
        authRepository: ApiAuthRepository(
          baseUrl: 'http://localhost:8000',
          client: client,
        ),
        sessionStore: MemorySessionStore(),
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

    expect(requests, ['POST /api/auth/otp/request']);
    expect(find.text('Cek WhatsApp.'), findsOneWidget);
    expect(find.text('Kode 6 digit dikirim ke 0812 3456 7890'), findsOneWidget);
    expect(find.text('Kirim ulang kode dalam 60s'), findsOneWidget);
    expect(find.byKey(const ValueKey('otp-input')), findsOneWidget);
  });

  testWidgets('OTP login validates password before requesting a code', (
    tester,
  ) async {
    await tester.pumpWidget(const KostaraPenyewaApp());

    await tester.enterText(find.byType(TextFormField).at(0), '081234567890');
    final otpButton = find.widgetWithText(
      OutlinedButton,
      'Masuk dengan OTP WhatsApp',
    );
    await tester.ensureVisible(otpButton);
    await tester.tap(otpButton);
    await tester.pumpAndSettle();

    expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);
    expect(find.text('Cek WhatsApp.'), findsNothing);
  });

  testWidgets('wrong credentials show backend error on LoginPage', (
    tester,
  ) async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'status': 'error',
          'message': 'Email atau password salah.',
        }),
        401,
      );
    });

    await tester.pumpWidget(
      KostaraPenyewaApp(
        authRepository: ApiAuthRepository(
          baseUrl: 'http://localhost:8000',
          client: client,
        ),
        sessionStore: MemorySessionStore(),
      ),
    );

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'rina@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'salah');
    final submitButton = find.widgetWithText(FilledButton, 'Masuk');
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Sandi salah!'), findsOneWidget);
    expect(find.text('Email atau password salah.'), findsNothing);
    expect(find.text('Email atau Nomor WhatsApp'), findsOneWidget);
  });

  testWidgets('OTP login validates WhatsApp and password before navigation', (
    tester,
  ) async {
    await tester.pumpWidget(const KostaraPenyewaApp());

    await tester.enterText(find.byType(TextFormField).at(0), 'bukan-nomor');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
    final otpButton = find.widgetWithText(
      OutlinedButton,
      'Masuk dengan OTP WhatsApp',
    );
    await tester.ensureVisible(otpButton);
    await tester.tap(otpButton);
    await tester.pumpAndSettle();

    expect(
      find.text('Masukkan email atau nomor WhatsApp yang valid.'),
      findsOneWidget,
    );
    expect(find.text('Verifikasi OTP'), findsNothing);
  });
}
