import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/keuangan_provider.dart';
import 'providers/komplain_pengumuman_provider.dart';
import 'providers/penghuni_provider.dart';
import 'providers/unit_provider.dart';
import 'screens/admin_shell_screen.dart';
import 'screens/login_admin_screen.dart';
import 'services/admin_service.dart';

import 'core/app_theme.dart';

void main() {
  runApp(const KostaraAdminApp());
}

class KostaraAdminApp extends StatelessWidget {
  const KostaraAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..checkSession()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => UnitProvider()),
        ChangeNotifierProvider(create: (_) => PenghuniProvider()),
        ChangeNotifierProvider(
          create: (_) => KeuanganProvider(service: AdminService()),
        ),
        ChangeNotifierProvider(
          create: (_) => KomplainPengumumanProvider(service: AdminService()),
        ),
      ],
      child: MaterialApp(
        title: 'Kostara Admin',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.isCheckingSession) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return auth.isLoggedIn
        ? const AdminShellScreen()
        : const LoginAdminScreen();
  }
}
