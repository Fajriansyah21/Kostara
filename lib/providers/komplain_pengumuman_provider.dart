import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/komplain_model.dart';
import '../models/pengumuman_model.dart';
import '../services/admin_service.dart';

// Provider manajemen state untuk daftar komplain kerusakan dan papan pengumuman berbasis Supabase
class KomplainPengumumanProvider extends ChangeNotifier {
  final AdminService _service;

  List<KomplainModel> _komplainList = [];
  List<PengumumanModel> _pengumumanList = [];
  bool _isLoadingKomplain = false;
  bool _isLoadingPengumuman = false;
  bool _isSubmitting = false;
  String? _errorKomplain;
  String? _errorPengumuman;

  KomplainPengumumanProvider({AdminService? service})
    : _service = service ?? AdminService();

  List<KomplainModel> get komplainList => _komplainList;
  List<PengumumanModel> get pengumumanList => _pengumumanList;
  bool get isLoadingKomplain => _isLoadingKomplain;
  bool get isLoadingPengumuman => _isLoadingPengumuman;
  bool get isSubmitting => _isSubmitting;
  String? get errorKomplain => _errorKomplain;
  String? get errorPengumuman => _errorPengumuman;

  // Menghitung jumlah komplain yang belum berstatus selesai untuk badge navigasi
  int get jumlahKomplainAktif =>
      _komplainList.where((item) => item.status != 'selesai').length;

  // Memuat daftar komplain dan pengumuman secara paralel
  Future<void> fetchAll() async {
    await Future.wait([fetchKomplain(), fetchPengumuman()]);
  }

  // Mengambil daftar laporan kerusakan dari Supabase sesuai filter status opsional
  Future<void> fetchKomplain({String? status}) async {
    _isLoadingKomplain = true;
    _errorKomplain = null;
    notifyListeners();

    try {
      _komplainList = await _service.getKomplain(status: status);
    } catch (error) {
      _errorKomplain = _errorText(error);
    } finally {
      _isLoadingKomplain = false;
      notifyListeners();
    }
  }

  // Mengambil daftar pengumuman terbaru dari Supabase
  Future<void> fetchPengumuman() async {
    _isLoadingPengumuman = true;
    _errorPengumuman = null;
    notifyListeners();

    try {
      _pengumumanList = await _service.getPengumuman();
    } catch (error) {
      _errorPengumuman = _errorText(error);
    } finally {
      _isLoadingPengumuman = false;
      notifyListeners();
    }
  }

  // Memperbarui status komplain secara berurutan lalu menyegarkan daftar komplain
  Future<String?> updateStatusKomplain(
    int id, {
    required String status,
    String? catatanAdmin,
  }) async {
    _startSubmitting();
    try {
      await _service.updateStatusKomplain(
        id,
        status: status,
        catatanAdmin: catatanAdmin,
      );
      await _safeRefreshKomplain();
      return null;
    } catch (error) {
      final message = _errorText(error);
      _errorKomplain = message;
      return message;
    } finally {
      _stopSubmitting();
    }
  }

  // Menambahkan pengumuman baru ke Supabase lalu menyegarkan daftar pengumuman
  Future<String?> createPengumuman({
    required String judul,
    required String isi,
  }) async {
    _startSubmitting();
    try {
      await _service.createPengumuman(judul: judul, isi: isi);
      await _safeRefreshPengumuman();
      return null;
    } catch (error) {
      final message = _errorText(error);
      _errorPengumuman = message;
      return message;
    } finally {
      _stopSubmitting();
    }
  }

  // Memperbarui pengumuman di Supabase lalu menyegarkan daftar pengumuman
  Future<String?> updatePengumuman(
    int id, {
    required String judul,
    required String isi,
  }) async {
    _startSubmitting();
    try {
      await _service.updatePengumuman(id, judul: judul, isi: isi);
      await _safeRefreshPengumuman();
      return null;
    } catch (error) {
      final message = _errorText(error);
      _errorPengumuman = message;
      return message;
    } finally {
      _stopSubmitting();
    }
  }

  // Menghapus pengumuman dari Supabase lalu menyegarkan daftar pengumuman
  Future<String?> deletePengumuman(int id) async {
    _startSubmitting();
    try {
      await _service.deletePengumuman(id);
      await _safeRefreshPengumuman();
      return null;
    } catch (error) {
      final message = _errorText(error);
      _errorPengumuman = message;
      return message;
    } finally {
      _stopSubmitting();
    }
  }

  // Menyegarkan daftar komplain secara aman tanpa menggagalkan hasil utama update
  Future<void> _safeRefreshKomplain() async {
    try {
      await fetchKomplain();
    } catch (_) {}
  }

  // Menyegarkan daftar pengumuman secara aman tanpa menggagalkan hasil utama CRUD
  Future<void> _safeRefreshPengumuman() async {
    try {
      await fetchPengumuman();
    } catch (_) {}
  }

  void _startSubmitting() {
    _isSubmitting = true;
    _errorKomplain = null;
    _errorPengumuman = null;
    notifyListeners();
  }

  void _stopSubmitting() {
    _isSubmitting = false;
    notifyListeners();
  }

  // Menghapus awalan teknis 'Exception: ' agar pesan kesalahan ramah dibaca pengguna
  String _errorText(Object error) {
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
