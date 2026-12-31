import 'package:flutter/foundation.dart';

import '../models/komplain_model.dart';
import '../models/pengumuman_model.dart';
import '../services/admin_service.dart';
import '../services/api_service.dart';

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

  int get jumlahKomplainAktif =>
      _komplainList.where((item) => item.status != 'selesai').length;

  Future<void> fetchAll() async {
    await Future.wait([fetchKomplain(), fetchPengumuman()]);
  }

  Future<void> fetchKomplain({String? status}) async {
    _isLoadingKomplain = true;
    _errorKomplain = null;
    notifyListeners();

    try {
      _komplainList = await _service.getKomplain(status: status);
    } on ApiException catch (error) {
      _errorKomplain = error.message;
    } catch (error) {
      _errorKomplain = _errorText(error);
    } finally {
      _isLoadingKomplain = false;
      notifyListeners();
    }
  }

  Future<void> fetchPengumuman() async {
    _isLoadingPengumuman = true;
    _errorPengumuman = null;
    notifyListeners();

    try {
      _pengumumanList = await _service.getPengumuman();
    } on ApiException catch (error) {
      _errorPengumuman = error.message;
    } catch (error) {
      _errorPengumuman = _errorText(error);
    } finally {
      _isLoadingPengumuman = false;
      notifyListeners();
    }
  }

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
      await fetchKomplain();
      return null;
    } catch (error) {
      final message = _errorText(error);
      _errorKomplain = message;
      return message;
    } finally {
      _stopSubmitting();
    }
  }

  Future<String?> createPengumuman({
    required String judul,
    required String isi,
  }) async {
    _startSubmitting();
    try {
      await _service.createPengumuman(judul: judul, isi: isi);
      await fetchPengumuman();
      return null;
    } catch (error) {
      final message = _errorText(error);
      _errorPengumuman = message;
      return message;
    } finally {
      _stopSubmitting();
    }
  }

  Future<String?> updatePengumuman(
    int id, {
    required String judul,
    required String isi,
  }) async {
    _startSubmitting();
    try {
      await _service.updatePengumuman(id, judul: judul, isi: isi);
      await fetchPengumuman();
      return null;
    } catch (error) {
      final message = _errorText(error);
      _errorPengumuman = message;
      return message;
    } finally {
      _stopSubmitting();
    }
  }

  Future<String?> deletePengumuman(int id) async {
    _startSubmitting();
    try {
      await _service.deletePengumuman(id);
      await fetchPengumuman();
      return null;
    } catch (error) {
      final message = _errorText(error);
      _errorPengumuman = message;
      return message;
    } finally {
      _stopSubmitting();
    }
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

  String _errorText(Object error) {
    if (error is ApiException) return error.message;
    return error.toString();
  }
}
