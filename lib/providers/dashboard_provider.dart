import 'package:flutter/foundation.dart';

import '../core/format_helper.dart';
import '../models/dashboard_model.dart';
import '../services/api_service.dart';

class DashboardProvider extends ChangeNotifier {
  final ApiService _api;

  DashboardModel? _dashboard;
  String _periode = FormatHelper.periodeSekarang();
  bool _isLoading = false;
  String? _errorMessage;

  DashboardProvider({ApiService? apiService})
    : _api = apiService ?? ApiService();

  DashboardModel? get dashboard => _dashboard;
  String get periode => _periode;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchDashboard({String? bulan}) async {
    if (bulan != null) {
      _periode = bulan;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _api.get(
        '/admin/dashboard',
        query: {'bulan': _periode},
      );
      _dashboard = DashboardModel.fromApiResponse(res);
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _dashboard = null;
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }
}
