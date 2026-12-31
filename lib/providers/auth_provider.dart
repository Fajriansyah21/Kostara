import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';
import '../models/user_model.dart';

// Provider autentikasi multi-role (admin & penyewa) berbasis Supabase Auth dan tabel public.users
class AuthProvider extends ChangeNotifier {
  // Profil pengguna aktif hasil pembacaan tabel public.users
  UserModel? _user;

  // Status proses pemeriksaan sesi awal saat aplikasi pertama kali dibuka
  bool _isCheckingSession = true;

  // Status proses permintaan masuk, daftar, atau keluar yang sedang berlangsung
  bool _isLoading = false;

  // Pesan kesalahan ramah berbahasa Indonesia untuk ditampilkan di antarmuka
  String? _errorMessage;

  // Pesan informasi netral (misalnya pemberitahuan konfirmasi email)
  String? _infoMessage;

  // Langganan perubahan status autentikasi Supabase agar sesi selalu sinkron
  StreamSubscription<AuthState>? _authSubscription;

  // Getter profil pengguna aktif
  UserModel? get user => _user;

  // Getter status login berdasarkan ketersediaan profil pengguna
  bool get isLoggedIn => _user != null;

  // Getter status pemeriksaan sesi awal
  bool get isCheckingSession => _isCheckingSession;

  // Getter status loading operasi autentikasi
  bool get isLoading => _isLoading;

  // Getter pesan kesalahan terakhir
  String? get errorMessage => _errorMessage;

  // Getter pesan informasi terakhir
  String? get infoMessage => _infoMessage;

  // Membersihkan pesan kesalahan dan informasi saat pengguna berpindah tab autentikasi
  void clearMessages() {
    if (_errorMessage != null || _infoMessage != null) {
      _errorMessage = null;
      _infoMessage = null;
      notifyListeners();
    }
  }

  // Pemeriksaan sesi pengguna saat aplikasi dijalankan serta pemasangan listener perubahan auth
  Future<void> checkSession() async {
    if (!SupabaseConfig.isConfigured) {
      _user = null;
      _errorMessage =
          'Koneksi server belum dikonfigurasi. Jalankan aplikasi dengan parameter SUPABASE_URL dan SUPABASE_ANON_KEY.';
      _isCheckingSession = false;
      notifyListeners();
      return;
    }

    try {
      final supabase = SupabaseConfig.getSupabase();

      // Memasang listener perubahan status autentikasi satu kali
      _authSubscription ??= supabase.auth.onAuthStateChange.listen((data) {
        final event = data.event;
        if (event == AuthChangeEvent.signedOut) {
          _user = null;
          notifyListeners();
        }
      });

      final session = supabase.auth.currentSession;
      if (session == null) {
        _user = null;
        return;
      }

      // Pengambilan profil dan peran pengguna dari tabel public.users
      final profile = await _fetchUserProfile(session.user.id);
      _user = profile;
    } catch (_) {
      _user = null;
    } finally {
      _isCheckingSession = false;
      notifyListeners();
    }
  }

  // Proses masuk menggunakan email dan kata sandi melalui Supabase Auth
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    if (!SupabaseConfig.isConfigured) {
      _errorMessage =
          'Koneksi server belum dikonfigurasi. Hubungi pengelola sistem.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      final supabase = SupabaseConfig.getSupabase();
      final response = await supabase.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final authUser = response.user;
      if (authUser == null) {
        _errorMessage = 'Gagal masuk. Silakan periksa kembali akun Anda.';
        return false;
      }

      // Pengambilan profil dan peran pengguna dari tabel public.users
      final profile = await _fetchUserProfile(authUser.id);
      if (profile == null) {
        _errorMessage =
            'Profil akun belum tersedia. Silakan hubungi pengelola Kostara.';
        await supabase.auth.signOut();
        return false;
      }

      _user = profile;
      return true;
    } on AuthException catch (e) {
      _errorMessage = _mapAuthError(e.message);
      return false;
    } on PostgrestException catch (_) {
      _errorMessage = 'Gagal memuat profil akun. Silakan coba lagi.';
      return false;
    } catch (_) {
      _errorMessage =
          'Terjadi gangguan saat masuk. Periksa koneksi internet Anda.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Proses pendaftaran akun baru untuk peran penyewa maupun admin
  Future<bool> register({
    required String namaLengkap,
    required String email,
    required String noHp,
    required String password,
    required String role,
    String? kodeAdmin,
  }) async {
    if (!SupabaseConfig.isConfigured) {
      _errorMessage =
          'Koneksi server belum dikonfigurasi. Hubungi pengelola sistem.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      final supabase = SupabaseConfig.getSupabase();

      // Metadata pendaftaran dikirim ke trigger basis data Supabase
      final metadata = <String, dynamic>{
        'nama_lengkap': namaLengkap.trim(),
        'no_hp': noHp.trim(),
        'role': role,
        if (role == 'admin') 'kode_admin': (kodeAdmin ?? '').trim(),
      };

      final response = await supabase.auth.signUp(
        email: email.trim(),
        password: password,
        data: metadata,
      );

      // Jika sesi langsung aktif (konfirmasi email nonaktif), muat profil dan arahkan masuk
      final session = response.session;
      final authUser = response.user;
      if (session != null && authUser != null) {
        final profile = await _fetchUserProfile(authUser.id);
        if (profile != null) {
          _user = profile;
          return true;
        }
      }

      // Jika sesi belum langsung aktif, tampilkan informasi verifikasi email
      _infoMessage =
          'Pendaftaran berhasil. Silakan periksa email Anda untuk verifikasi lalu masuk.';
      return true;
    } on AuthException catch (e) {
      _errorMessage = _mapAuthError(e.message, isRegister: true);
      return false;
    } on PostgrestException catch (_) {
      _errorMessage = 'Data pendaftaran gagal disimpan. Silakan coba lagi.';
      return false;
    } catch (_) {
      _errorMessage =
          'Terjadi gangguan saat mendaftar. Periksa koneksi internet Anda.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Proses keluar dari sesi Supabase dan pengosongan profil lokal
  Future<void> logout() async {
    if (SupabaseConfig.isConfigured) {
      try {
        await SupabaseConfig.getSupabase().auth.signOut();
      } catch (_) {
        // Tetap bersihkan status pengguna di memori meski jaringan sedang bermasalah
      }
    }
    _user = null;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();
  }

  // Mengambil satu baris profil pengguna berdasarkan UUID dari tabel public.users
  Future<UserModel?> _fetchUserProfile(String uid) async {
    final supabase = SupabaseConfig.getSupabase();
    final row = await supabase
        .from('users')
        .select('id, nama_lengkap, email, no_hp, role')
        .eq('id', uid)
        .maybeSingle();

    if (row == null) {
      return null;
    }
    return UserModel.fromJson(row);
  }

  // Menerjemahkan pesan error teknis Supabase Auth menjadi pesan ramah berbahasa Indonesia
  String _mapAuthError(String rawMessage, {bool isRegister = false}) {
    final lower = rawMessage.toLowerCase();

    if (lower.contains('database error saving new user')) {
      return 'Pendaftaran gagal. Pastikan kode registrasi pengelola benar serta email dan nomor WhatsApp belum terdaftar.';
    }
    if (lower.contains('user already registered') ||
        lower.contains('already exists')) {
      return 'Email ini sudah terdaftar. Silakan masuk menggunakan akun Anda.';
    }
    if (lower.contains('invalid login credentials')) {
      return 'Email atau kata sandi tidak sesuai.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Email belum diverifikasi. Silakan cek kotak masuk email Anda.';
    }
    if (lower.contains('password') && lower.contains('6')) {
      return 'Kata sandi minimal 6 karakter.';
    }
    if (lower.contains('invalid') && lower.contains('email')) {
      return 'Format email tidak valid.';
    }
    if (lower.contains('network') || lower.contains('socket')) {
      return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
    }

    return isRegister
        ? 'Pendaftaran belum berhasil. Periksa kembali data yang Anda masukkan.'
        : 'Gagal masuk. Silakan periksa kembali email dan kata sandi Anda.';
  }

  @override
  void dispose() {
    // Membersihkan langganan stream autentikasi agar tidak terjadi kebocoran memori
    _authSubscription?.cancel();
    super.dispose();
  }
}
