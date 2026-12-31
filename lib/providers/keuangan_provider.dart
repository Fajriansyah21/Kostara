import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/format_helper.dart';
import '../models/tagihan_model.dart';
import '../models/transaksi_keuangan_model.dart';
import '../services/admin_service.dart';

// Provider manajemen state untuk Arus Kas, Tagihan Iuran Sampah, dan Pengingat WhatsApp berbasis Supabase
class KeuanganProvider extends ChangeNotifier {
  final AdminService _service;

  String _selectedBulan = FormatHelper.periodeSekarang();
  List<TransaksiKeuanganModel> _transaksi = [];
  double _pemasukan = 0;
  double _pengeluaran = 0;
  double _keuntunganBersih = 0;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  KeuanganProvider({AdminService? service})
    : _service = service ?? AdminService();

  String get selectedBulan => _selectedBulan;
  List<TransaksiKeuanganModel> get transaksi => _transaksi;
  double get pemasukan => _pemasukan;
  double get pengeluaran => _pengeluaran;
  double get keuntunganBersih => _keuntunganBersih;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  // Mengubah periode bulan aktif dan memuat ulang arus kas
  Future<void> setBulan(String bulan) async {
    _selectedBulan = bulan;
    await fetchKeuangan();
  }

  // Mengambil daftar transaksi dan ringkasan arus kas bulan terpilih dari Supabase
  Future<void> fetchKeuangan({String? bulan}) async {
    if (bulan != null && bulan.trim().isNotEmpty) {
      _selectedBulan = bulan.trim();
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _service.getArusKas(bulan: _selectedBulan);
      _transaksi = response.items;
      _pemasukan = response.pemasukan;
      _pengeluaran = response.pengeluaran;
      _keuntunganBersih = response.keuntunganBersih;
    } on PostgrestException catch (error) {
      _errorMessage = error.message.trim().isNotEmpty
          ? error.message.trim()
          : 'Data arus kas belum dapat dimuat.';
    } catch (error) {
      _errorMessage = _cleanErrorText(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Menyimpan transaksi keuangan manual baru lalu menyegarkan daftar arus kas secara aman
  Future<String?> createTransaksi({
    required String jenis,
    required String kategori,
    required double nominal,
    required String deskripsi,
    required String tanggal,
  }) async {
    _startSubmitting();
    try {
      await _service.createKeuangan(
        jenis: jenis,
        kategori: kategori,
        nominal: nominal,
        deskripsi: deskripsi,
        tanggal: tanggal,
      );
      await _safeRefreshKeuangan();
      return null;
    } catch (error) {
      final message = _cleanErrorText(error);
      _errorMessage = message;
      return message;
    } finally {
      _stopSubmitting();
    }
  }

  // Memperbarui transaksi keuangan manual lalu menyegarkan daftar arus kas secara aman
  Future<String?> updateTransaksi(
    int id, {
    required String jenis,
    required String kategori,
    required double nominal,
    required String deskripsi,
    required String tanggal,
  }) async {
    _startSubmitting();
    try {
      await _service.updateKeuangan(
        id,
        jenis: jenis,
        kategori: kategori,
        nominal: nominal,
        deskripsi: deskripsi,
        tanggal: tanggal,
      );
      await _safeRefreshKeuangan();
      return null;
    } catch (error) {
      final message = _cleanErrorText(error);
      _errorMessage = message;
      return message;
    } finally {
      _stopSubmitting();
    }
  }

  // Menghapus transaksi keuangan manual lalu menyegarkan daftar arus kas secara aman
  Future<String?> deleteTransaksi(int id) async {
    _startSubmitting();
    try {
      await _service.deleteKeuangan(id);
      await _safeRefreshKeuangan();
      return null;
    } catch (error) {
      final message = _cleanErrorText(error);
      _errorMessage = message;
      return message;
    } finally {
      _stopSubmitting();
    }
  }

  // Menjalankan RPC generate_tagihan_sampah dengan nominal default Rp30.000/bulan
  Future<({GenerateSampahResult? data, String? error})> generateTagihanSampah({
    required String periode,
    double nominal = 30000,
    String? jatuhTempo,
  }) async {
    _startSubmitting();
    try {
      final data = await _service.generateTagihanSampah(
        periode: periode,
        nominal: nominal,
        jatuhTempo: jatuhTempo,
      );
      return (data: data, error: null);
    } catch (error) {
      final message = _cleanErrorText(error);
      _errorMessage = message;
      return (data: null, error: message);
    } finally {
      _stopSubmitting();
    }
  }

  // Membuat pengingat WhatsApp langsung dari objek TagihanModel dan mencatat reminder_sent_at
  Future<({RemindWaResult? data, String? error})> kirimPengingatWaTagihan(
    TagihanModel tagihan,
  ) async {
    _startSubmitting();
    try {
      final data = await _service.kirimPengingatWaTagihan(tagihan);
      return (data: data, error: null);
    } catch (error) {
      final message = _cleanErrorText(error);
      _errorMessage = message;
      return (data: null, error: message);
    } finally {
      _stopSubmitting();
    }
  }

  // Membuat pengingat WhatsApp berdasarkan ID tagihan
  Future<({RemindWaResult? data, String? error})> remindTagihanWa(
    int tagihanId,
  ) async {
    _startSubmitting();
    try {
      final data = await _service.remindTagihanWa(tagihanId);
      return (data: data, error: null);
    } catch (error) {
      final message = _cleanErrorText(error);
      _errorMessage = message;
      return (data: null, error: message);
    } finally {
      _stopSubmitting();
    }
  }

  // Menyegarkan arus kas tanpa menggagalkan hasil utama simpan/ubah/hapus transaksi
  Future<void> _safeRefreshKeuangan() async {
    try {
      await fetchKeuangan();
    } catch (_) {
      // Mengabaikan error refresh lanjutan agar status simpan utama tetap sukses
    }
  }

  void _startSubmitting() {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
  }

  void _stopSubmitting() {
    _isSubmitting = false;
    notifyListeners();
  }

  // Menghapus awalan teknis 'Exception: ' agar pesan error ramah dibaca pengguna
  String _cleanErrorText(Object error) {
    if (error is PostgrestException && error.message.trim().isNotEmpty) {
      return error.message.trim();
    }
    final text = error.toString();
    if (text.startsWith('Exception: ')) {
      return text.substring('Exception: '.length);
    }
    return text;
  }
}
