import 'package:flutter/foundation.dart';

import '../core/validators.dart';
import '../models/auth_models.dart';
import '../services/auth_repository.dart';

class LoginProvider extends ChangeNotifier {
  LoginProvider(this.repository);

  final AuthRepository? repository;
  bool _loading = false;
  String? _error;

  bool get loading => _loading;
  String? get error => _error;

  Future<OtpRequest?> requestOtp({
    required String noHp,
    required String password,
  }) async {
    final phoneError = validateWhatsApp(noHp);
    if (phoneError != null) {
      _error = phoneError;
      notifyListeners();
      return null;
    }
    final passwordError = validatePassword(password);
    if (passwordError != null) {
      _error = passwordError;
      notifyListeners();
      return null;
    }
    final authRepository = repository;
    if (authRepository == null) {
      _error = 'Koneksi API belum dikonfigurasi.';
      notifyListeners();
      return null;
    }

    _loading = true;
    _error = null;
    notifyListeners();
    try {
      return await authRepository.requestOtp(noHp: noHp.trim());
    } on ApiException catch (error) {
      _error = error.message;
    } catch (_) {
      _error = 'Tidak dapat mengirim kode OTP.';
    } finally {
      _loading = false;
      notifyListeners();
    }
    return null;
  }

  Future<AuthSession?> login({
    required String emailOrPhone,
    required String password,
  }) async {
    final contactError = validateContact(emailOrPhone);
    if (contactError != null) {
      _error = contactError;
      notifyListeners();
      return null;
    }
    final passwordError = validatePassword(password);
    if (passwordError != null) {
      _error = passwordError;
      notifyListeners();
      return null;
    }
    final authRepository = repository;
    if (authRepository == null) {
      _error = 'Koneksi API belum dikonfigurasi.';
      notifyListeners();
      return null;
    }

    _loading = true;
    _error = null;
    notifyListeners();
    try {
      return await authRepository.login(
        email: emailOrPhone.trim(),
        password: password,
      );
    } on ApiException catch (error) {
      _error = error.statusCode == 401 ? 'Sandi salah!' : error.message;
    } catch (_) {
      _error = 'Tidak dapat terhubung ke server.';
    } finally {
      _loading = false;
      notifyListeners();
    }
    return null;
  }
}
