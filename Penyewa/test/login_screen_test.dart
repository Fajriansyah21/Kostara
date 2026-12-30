import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kostara_penyewa/Aplikasi/Login.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('login screen shows Kostara tenant design', (tester) async {
    await tester.pumpWidget(const KostaraPenyewaApp());

    expect(find.text('KOSTARA'), findsOneWidget);
    expect(find.text('PENGHUNI'), findsOneWidget);
    expect(find.text('HUNIAN\nTENANG.'), findsOneWidget);
    expect(find.text('MASUK'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
  });

  testWidgets('submitting login calls API, saves token, and loads HomePage', (tester) async {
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

    await tester.enterText(find.byType(TextFormField).at(0), 'rina@example.com');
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

    expect(find.text('Masuk ke hunianmu'), findsOneWidget);
    expect(store.session, isNull);
    expect(requests, ['POST /api/auth/login', 'GET /api/profil', 'POST /api/auth/logout']);
  });

  testWidgets('wrong credentials show backend error on LoginPage', (tester) async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({'status': 'error', 'message': 'Email atau password salah.'}),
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

    await tester.enterText(find.byType(TextFormField).at(0), 'rina@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'salah');
    final submitButton = find.widgetWithText(FilledButton, 'Masuk');
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Email atau password salah.'), findsOneWidget);
    expect(find.text('Masuk ke hunianmu'), findsOneWidget);
  });
}
