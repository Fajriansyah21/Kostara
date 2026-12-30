import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../models/unit_model.dart';
import '../services/admin_service.dart';

typedef JsonMap = Map<String, dynamic>;

class UnitProvider extends ChangeNotifier {
  final AdminService _adminService = AdminService();

  List<UnitModel> _units = [];
  String? _selectedStatus;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  List<UnitModel> get units => _units;
  String? get selectedStatus => _selectedStatus;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  List<UnitModel> get filteredUnits {
    if (_selectedStatus == null || _selectedStatus!.isEmpty) return _units;
    return _units.where((u) => u.status == _selectedStatus).toList();
  }

  int countByStatus(String? status) {
    if (status == null || status.isEmpty) return _units.length;
    return _units.where((u) => u.status == status).length;
  }

  void setFilter(String? status) {
    _selectedStatus = status;
    notifyListeners();
  }

  Future<void> fetchUnits() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final data = await _adminService.getUnits();
      final list = (data['data'] as List<dynamic>?)
          ?.map((e) => UnitModel.fromJson(e as Map<String, dynamic>))
          .toList() ?? [];
      _units = list;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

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
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<(UnitModel?, String?)> saveUnit({int? id, required JsonMap payload}) async {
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
      final msg = e.toString();
      _errorMessage = msg;
      return (null, msg);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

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
      final msg = e.toString();
      _errorMessage = msg;
      notifyListeners();
      return msg;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<String?> uploadFotoUnit(int unitId, {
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
      final msg = e.toString();
      _errorMessage = msg;
      notifyListeners();
      return msg;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<String?> deleteFotoUnit(int unitId, int fotoId) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _adminService.deleteFotoUnit(unitId, fotoId);
      await refreshUnitDetail(unitId);
      return null;
    } catch (e) {
      final msg = e.toString();
      _errorMessage = msg;
      notifyListeners();
      return msg;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
