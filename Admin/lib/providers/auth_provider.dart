import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  static const String _userCacheKey = 'cached_admin_user';

  final ApiService _api;

  UserModel? _user;
  String? _token;
  bool _isCheckingSession = true;
  bool _isLoading = false;
  String? _errorMessage;

  AuthProvider({ApiService? apiService}) : _api = apiService ?? ApiService();

  ApiService get api => _api;
  UserModel? get user => _user;
  String? get token => _token;
  bool get isLoggedIn => _token != null && _token!.isNotEmpty && _user != null;
  bool get isCheckingSession => _isCheckingSession;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> checkSession() async {
    try {
      final savedToken = await _api.getToken();
      if (savedToken == null || savedToken.isEmpty) {
        _token = null;
        _user = null;
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final savedUser = prefs.getString(_userCacheKey);
      _token = savedToken;
      if (savedUser != null && savedUser.isNotEmpty) {
        _user = UserModel.fromJson(
          jsonDecode(savedUser) as Map<String, dynamic>,
        );
      }

      final res = await _api.get('/profil');
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final userJson = data['user'] is Map<String, dynamic>
          ? data['user'] as Map<String, dynamic>
          : data;
      final freshUser = UserModel.fromJson(userJson);

      if (freshUser.role != 'admin') {
        await _clearLocalSession();
        return;
      }

      _user = freshUser;
      await prefs.setString(_userCacheKey, jsonEncode(freshUser.toJson()));
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await _clearLocalSession();
      }
    } finally {
      _isCheckingSession = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _api.post('/admin/login', {
        'email': email.trim(),
        'password': password,
      }, auth: false);
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final token = (data['token'] ?? '').toString();
      final user = UserModel.fromJson(
        data['user'] as Map<String, dynamic>? ?? {},
      );

      if (user.role != 'admin' || token.isEmpty) {
        _errorMessage = 'Akun ini tidak memiliki akses administrator.';
        return false;
      }

      await _api.saveToken(token);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userCacheKey, jsonEncode(user.toJson()));

      _token = token;
      _user = user;
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      await _api.post('/auth/logout', {});
    } catch (_) {
      // Tetap hapus sesi lokal meski server sedang tidak terjangkau
    }
    await _clearLocalSession();
    notifyListeners();
  }

  Future<void> _clearLocalSession() async {
    _token = null;
    _user = null;
    await _api.clearToken();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userCacheKey);
  }
}
