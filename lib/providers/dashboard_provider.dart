import 'package:flutter/foundation.dart';

import '../core/format_helper.dart';
import '../models/dashboard_model.dart';
import '../services/admin_service.dart';

// Provider manajemen state untuk memuat dan menyimpan ringkasan dashboard admin dari Supabase
class DashboardProvider extends ChangeNotifier {
  final AdminService _adminService;

  DashboardModel? _dashboard;
  String _periode = FormatHelper.periodeSekarang();
  bool _isLoading = false;
  String? _errorMessage;

  DashboardProvider({AdminService? adminService})
    : _adminService = adminService ?? AdminService();

  DashboardModel? get dashboard => _dashboard;
  String get periode => _periode;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Memuat ulang data ringkasan dashboard berdasarkan periode bulan terpilih
  Future<void> fetchDashboard({String? bulan}) async {
    if (bulan != null && bulan.trim().isNotEmpty) {
      _periode = bulan.trim();
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Mengambil data ringkasan dari Supabase melalui AdminService
      final res = await _adminService.getDashboard(bulan: _periode);
      _dashboard = DashboardModel.fromApiResponse(res);
      _periode = _dashboard!.periode;
    } catch (e) {
      // Menangkap seluruh jenis error Supabase atau jaringan dengan pesan bersih
      _errorMessage = _cleanErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Menghapus awalan teknis 'Exception: ' agar pesan kesalahan ramah dibaca pengguna
  String _cleanErrorMessage(Object error) {
    final text = error.toString();
    if (text.startsWith('Exception: ')) {
      return text.substring('Exception: '.length);
    }
    return 'Ringkasan dashboard belum dapat dimuat. Silakan coba lagi.';
  }

  // Mengosongkan state dashboard saat admin keluar dari aplikasi
  void clear() {
    _dashboard = null;
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }
}
