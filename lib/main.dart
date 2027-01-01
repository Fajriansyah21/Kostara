import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_theme.dart';
import 'core/supabase_config.dart';
import 'providers/auth_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/keuangan_provider.dart';
import 'providers/komplain_pengumuman_provider.dart';
import 'providers/penghuni_provider.dart';
import 'providers/penyewa_provider.dart';
import 'providers/unit_provider.dart';
import 'screens/admin_shell_screen.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/penyewa/penyewa_shell_screen.dart';
import 'services/admin_service.dart';

// Titik masuk utama aplikasi Flutter multi-role Kostara
Future<void> main() async {
  // Memastikan binding Flutter siap sebelum inisialisasi layanan asinkron
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Supabase hanya jika parameter URL dan publishable key tersedia
  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.anonKey,
    );
  }

  runApp(const KostaraAdminApp());
}

// Root widget aplikasi Kostara beserta registrasi seluruh provider state
class KostaraAdminApp extends StatelessWidget {
  const KostaraAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Provider autentikasi multi-role sekaligus pengecekan sesi awal
        ChangeNotifierProvider(create: (_) => AuthProvider()..checkSession()),
        // Provider layar admin yang masih dipertahankan selama migrasi bertahap
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => UnitProvider()),
        ChangeNotifierProvider(create: (_) => PenghuniProvider()),
        ChangeNotifierProvider(
          create: (_) => KeuanganProvider(service: AdminService()),
        ),
        ChangeNotifierProvider(
          create: (_) => KomplainPengumumanProvider(service: AdminService()),
        ),
        // Provider state khusus alur penyewa
        ChangeNotifierProvider(create: (_) => PenyewaProvider()),
      ],
      child: MaterialApp(
        title: 'Kostara',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const RoleGate(),
      ),
    );
  }
}

// Pengarah halaman awal berdasarkan status sesi dan peran pengguna dari public.users
class RoleGate extends StatelessWidget {
  const RoleGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Menampilkan indikator muat Deep Ocean di latar Warm Ivory saat memeriksa sesi
    if (auth.isCheckingSession) {
      return const Scaffold(
        backgroundColor: KostaraColors.warmIvory,
        body: Center(
          child: CircularProgressIndicator(color: KostaraColors.deepOcean),
        ),
      );
    }

    // Jika belum masuk, arahkan ke layar autentikasi terpadu
    if (!auth.isLoggedIn) {
      return const AuthScreen();
    }

    // Mengarahkan ke antarmuka Admin atau Penyewa sesuai peran akun
    if (auth.user!.isAdmin) {
      return const AdminShellScreen();
    }

    return const PenyewaShellScreen();
  }
}
