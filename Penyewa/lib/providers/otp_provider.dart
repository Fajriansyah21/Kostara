import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_config.dart';
import '../models/auth_models.dart';
import '../services/auth_repository.dart';

class OtpProvider extends ChangeNotifier {
  OtpProvider({
    required this.repository,
    required this.phone,
    required this.sessionStore,
    required OtpRequest initialRequest,
  }) : _status = initialRequest.otpDebug == null
           ? 'Kode OTP telah dikirim ke WhatsApp Anda.'
           : 'Kode simulasi diisi otomatis untuk pengujian.',
       _code = initialRequest.otpDebug ?? '' {
    _startCountdown();
  }

  final AuthRepository repository;
  final String phone;
  final SessionStore? sessionStore;
  Timer? _timer;
  int _remainingSeconds = otpResendDelaySeconds;
  bool _sending = false;
  bool _verifying = false;
  String? _error;
  String _status;
  String _code;

  int get remainingSeconds => _remainingSeconds;
  bool get sending => _sending;
  bool get verifying => _verifying;
  String? get error => _error;
  String get status => _status;
  String get code => _code;
  bool get canVerify => _code.length == otpLength && !_verifying;

  void updateCode(String value) {
    final code = value.replaceAll(RegExp(r'[^0-9]'), '');
    _code = code.length > otpLength ? code.substring(0, otpLength) : code;
    _error = null;
    notifyListeners();
  }

  void setCode(String value) => updateCode(value);

  void _startCountdown() {
    _timer?.cancel();
    _remainingSeconds = otpResendDelaySeconds;
    notifyListeners();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds <= 1) {
        _remainingSeconds = 0;
        timer.cancel();
      } else {
        _remainingSeconds--;
      }
      notifyListeners();
    });
  }

  Future<void> resend() async {
    if (_remainingSeconds > 0 || _sending || _verifying) return;
    _sending = true;
    _error = null;
    _status = 'Mengirim kode OTP...';
    notifyListeners();
    try {
      final result = await repository.requestOtp(noHp: phone);
      _status = 'Kode OTP baru telah dikirim ke WhatsApp Anda.';
      _code = result.otpDebug ?? '';
      _startCountdown();
    } on ApiException catch (error) {
      _error = error.message;
      _status = 'Kode OTP belum berhasil dikirim.';
    } catch (_) {
      _error = 'Tidak dapat mengirim ulang kode OTP.';
      _status = 'Kode OTP belum berhasil dikirim.';
    } finally {
      _sending = false;
      notifyListeners();
    }
  }

  Future<AuthSession?> verify() async {
    if (!canVerify) return null;
    _verifying = true;
    _error = null;
    notifyListeners();
    try {
      final session = await repository.verifyOtp(noHp: phone, code: _code);
      await sessionStore?.save(session);
      return session;
    } on ApiException catch (error) {
      _error = error.statusCode == 401
          ? 'Kode OTP salah atau sudah kedaluwarsa.'
          : error.message;
    } catch (_) {
      _error = 'Tidak dapat memverifikasi kode OTP.';
    } finally {
      _verifying = false;
      notifyListeners();
    }
    return null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
