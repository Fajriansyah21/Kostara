import 'package:flutter/foundation.dart';

import '../core/format_helper.dart';
import '../models/transaksi_keuangan_model.dart';
import '../services/admin_service.dart';
import '../services/api_service.dart';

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

  KeuanganProvider({AdminService? service}) : _service = service ?? AdminService();

  String get selectedBulan => _selectedBulan;
  List<TransaksiKeuanganModel> get transaksi => _transaksi;
  double get pemasukan => _pemasukan;
  double get pengeluaran => _pengeluaran;
  double get keuntunganBersih => _keuntunganBersih;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  Future<void> setBulan(String bulan) async {
    _selectedBulan = bulan;
    await fetchKeuangan();
  }

  Future<void> fetchKeuangan({String? bulan}) async {
    if (bulan != null) {
      _selectedBulan = bulan;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _service.getKeuangan(bulan: _selectedBulan);
      _transaksi = response.items;
      _pemasukan = response.pemasukan;
      _pengeluaran = response.pengeluaran;
      _keuntunganBersih = response.keuntunganBersih;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (error) {
      _errorMessage = _errorText(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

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
      await fetchKeuangan();
      return null;
    } catch (error) {
      final message = _errorText(error);
      _errorMessage = message;
      return message;
    } finally {
      _stopSubmitting();
    }
  }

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
      await fetchKeuangan();
      return null;
    } catch (error) {
      final message = _errorText(error);
      _errorMessage = message;
      return message;
    } finally {
      _stopSubmitting();
    }
  }

  Future<String?> deleteTransaksi(int id) async {
    _startSubmitting();
    try {
      await _service.deleteKeuangan(id);
      await fetchKeuangan();
      return null;
    } catch (error) {
      final message = _errorText(error);
      _errorMessage = message;
      return message;
    } finally {
      _stopSubmitting();
    }
  }

  Future<({GenerateSampahResult? data, String? error})> generateTagihanSampah({
    required String periode,
    required double nominal,
    required String jatuhTempo,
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
      final message = _errorText(error);
      _errorMessage = message;
      return (data: null, error: message);
    } finally {
      _stopSubmitting();
    }
  }

  Future<({RemindWaResult? data, String? error})> remindTagihanWa(
    int tagihanId,
  ) async {
    _startSubmitting();
    try {
      final data = await _service.remindTagihanWa(tagihanId);
      return (data: data, error: null);
    } catch (error) {
      final message = _errorText(error);
      _errorMessage = message;
      return (data: null, error: message);
    } finally {
      _stopSubmitting();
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

  String _errorText(Object error) {
    if (error is ApiException) return error.message;
    return error.toString();
  }
}
