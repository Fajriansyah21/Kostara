import 'package:flutter/foundation.dart';

import '../models/unit_model.dart';
import '../services/admin_service.dart';

typedef JsonMap = Map<String, dynamic>;

// Provider manajemen state daftar unit kontrakan, filter status, dan foto unit berbasis Supabase
class UnitProvider extends ChangeNotifier {
  final AdminService _adminService = AdminService();

  // Seluruh daftar unit hasil query tabel public.unit_kontrakan
  List<UnitModel> _units = [];

  // Status filter aktif (null berarti menampilkan semua unit)
  String? _selectedStatus;

  // Penanda loading saat mengambil daftar unit
  bool _isLoading = false;

  // Penanda loading saat menyimpan, menghapus, atau mengunggah foto unit
  bool _isSubmitting = false;

  // Pesan kesalahan ramah berbahasa Indonesia
  String? _errorMessage;

  List<UnitModel> get units => _units;
  String? get selectedStatus => _selectedStatus;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  // Mengembalikan daftar unit sesuai filter status yang sedang aktif
  List<UnitModel> get filteredUnits {
    if (_selectedStatus == null || _selectedStatus!.isEmpty) return _units;
    return _units.where((u) => u.status == _selectedStatus).toList();
  }

  // Menghitung jumlah unit berdasarkan status untuk angka pada filter pill
  int countByStatus(String? status) {
    if (status == null || status.isEmpty) return _units.length;
    return _units.where((u) => u.status == status).length;
  }

  // Memperbarui filter status aktif lalu memberi tahu antarmuka
  void setFilter(String? status) {
    _selectedStatus = status;
    notifyListeners();
  }

  // Mengambil seluruh daftar unit dan foto dari Supabase
  Future<void> fetchUnits() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final data = await _adminService.getUnits();
      final list =
          (data['data'] as List<dynamic>?)
              ?.map((e) => UnitModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [];
      _units = list;
    } catch (e) {
      _errorMessage = _cleanErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Memuat ulang detail satu unit beserta foto terbarunya dari Supabase
  Future<UnitModel?> refreshUnitDetail(int id) async {
    try {
      final data = await _adminService.getUnitDetail(id);
      final unit = UnitModel.fromJson(data['data'] ?? data);
      final idx = _units.indexWhere((u) => u.id == id);
      if (idx != -1) {
        _units[idx] = unit;
      } else {
        _units.add(unit);
      }
      notifyListeners();
      return unit;
    } catch (e) {
      _errorMessage = _cleanErrorMessage(e);
      notifyListeners();
      return null;
    }
  }

  // Menyimpan unit baru atau memperbarui unit yang sudah ada di Supabase
  Future<(UnitModel?, String?)> saveUnit({
    int? id,
    required JsonMap payload,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final data = id == null
          ? await _adminService.createUnit(payload)
          : await _adminService.updateUnit(id, payload);
      final unit = UnitModel.fromJson(data['data'] ?? data);
      await fetchUnits();
      return (unit, null);
    } catch (e) {
      final msg = _cleanErrorMessage(e);
      _errorMessage = msg;
      return (null, msg);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // Menghapus unit beserta foto terkait di Supabase Storage
  Future<String?> deleteUnit(int id) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _adminService.deleteUnit(id);
      _units.removeWhere((u) => u.id == id);
      notifyListeners();
      return null;
    } catch (e) {
      final msg = _cleanErrorMessage(e);
      _errorMessage = msg;
      notifyListeners();
      return msg;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // Mengunggah foto unit menggunakan Uint8List ke bucket unit-public lalu menyegarkan detail unit
  Future<String?> uploadFotoUnit(
    int unitId, {
    required Uint8List bytes,
    required String filename,
    String? keterangan,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _adminService.uploadFotoUnit(
        unitId,
        bytes: bytes,
        filename: filename,
        keterangan: keterangan,
      );
      await refreshUnitDetail(unitId);
      return null;
    } catch (e) {
      final msg = _cleanErrorMessage(e);
      _errorMessage = msg;
      notifyListeners();
      return msg;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // Menghapus foto unit dari database dan bucket unit-public lalu menyegarkan detail unit
  Future<String?> deleteFotoUnit(int unitId, int fotoId) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _adminService.deleteFotoUnit(unitId, fotoId);
      await refreshUnitDetail(unitId);
      return null;
    } catch (e) {
      final msg = _cleanErrorMessage(e);
      _errorMessage = msg;
      notifyListeners();
      return msg;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // Menghapus awalan teknis 'Exception: ' agar pesan error tampil rapi di antarmuka
  String _cleanErrorMessage(Object error) {
    final text = error.toString();
    if (text.startsWith('Exception: ')) {
      return text.substring('Exception: '.length);
    }
    return text;
  }
}
