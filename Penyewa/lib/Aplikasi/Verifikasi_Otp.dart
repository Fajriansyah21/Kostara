// ignore_for_file: file_names

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'Login.dart';

class VerifikasiOtpPage extends StatefulWidget {
  const VerifikasiOtpPage({
    super.key,
    required this.phone,
    required this.otpRequest,
    required this.authRepository,
    this.sessionStore,
    this.codeController,
    this.autoVerify = true,
  });

  final String phone;
  final OtpRequest otpRequest;
  final AuthRepository authRepository;
  final SessionStore? sessionStore;
  final TextEditingController? codeController;
  final bool autoVerify;

  @override
  State<VerifikasiOtpPage> createState() => _VerifikasiOtpPageState();
}

class _VerifikasiOtpPageState extends State<VerifikasiOtpPage> {
  static const _resendDelay = 60;
  late final TextEditingController _codeController =
      widget.codeController ?? TextEditingController();
  late final bool _ownsCodeController = widget.codeController == null;
  final _codeFocusNode = FocusNode();
  Timer? _timer;
  int _remainingSeconds = _resendDelay;
  bool _sending = false;
  bool _verifying = false;
  String? _error;
  String _status = 'Kode OTP telah dikirim ke WhatsApp Anda.';

  @override
  void initState() {
    super.initState();
    _codeController.addListener(_handleCodeChanged);
    _startCountdown();
    final debugCode = widget.otpRequest.otpDebug;
    if (debugCode != null && debugCode.length == 6) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _setCode(debugCode, verify: widget.autoVerify);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.removeListener(_handleCodeChanged);
    if (_ownsCodeController) _codeController.dispose();
    _codeFocusNode.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _remainingSeconds = _resendDelay);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remainingSeconds <= 1) {
        _timer?.cancel();
        setState(() => _remainingSeconds = 0);
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _handleCodeChanged() {
    if (!mounted) return;
    final code = _codeController.text;
    setState(() {});
    if (code.length == 6 && !_verifying && widget.autoVerify) {
      _verify();
    }
  }

  void _setCode(String code, {required bool verify}) {
    final digits = code.replaceAll(RegExp(r'[^0-9]'), '').substring(0, 6);
    _codeController.value = TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
    if (verify) _verify();
  }

  Future<void> _resend() async {
    if (_remainingSeconds > 0 || _sending || _verifying) return;

    setState(() {
      _sending = true;
      _error = null;
      _status = 'Mengirim kode OTP...';
    });
    try {
      final result = await widget.authRepository.requestOtp(noHp: widget.phone);
      if (!mounted) return;
      _startCountdown();
      setState(() => _status = 'Kode OTP baru telah dikirim ke WhatsApp Anda.');
      if (result.otpDebug != null && result.otpDebug!.length == 6) {
        _setCode(result.otpDebug!, verify: widget.autoVerify);
      } else {
        _codeController.clear();
        _codeFocusNode.requestFocus();
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _status = 'Kode OTP belum berhasil dikirim.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Tidak dapat mengirim ulang kode OTP.';
          _status = 'Kode OTP belum berhasil dikirim.';
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _verify() async {
    final code = _codeController.text;
    if (code.length != 6 || _verifying) return;

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      final session = await widget.authRepository.verifyOtp(
        noHp: widget.phone,
        code: code,
      );
      await widget.sessionStore?.save(session);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => HomePage(
            session: session,
            authRepository: widget.authRepository,
            sessionStore: widget.sessionStore,
          ),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _error = error.statusCode == 401
            ? 'Kode OTP salah atau sudah kedaluwarsa.'
            : error.message;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _verifying = false;
          _error = 'Tidak dapat memverifikasi kode OTP.';
        });
      }
    }
  }

  String _displayPhone(String phone) {
    final local = phone.startsWith('62') ? '0${phone.substring(2)}' : phone;
    if (local.length < 8) return local;
    return local.replaceFirstMapped(
      RegExp(r'^(\d{4})(\d{4})(\d+)$'),
      (match) => '${match[1]} ${match[2]} ${match[3]}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final digits = _codeController.text;
    final horizontalPadding = (MediaQuery.sizeOf(context).width * 0.055).clamp(
      16.0,
      32.0,
    );
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            24,
            horizontalPadding,
            28,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    tooltip: 'Kembali ke login',
                    onPressed: _verifying
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(height: 42),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE5D7),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.chat_bubble_outline_rounded, size: 16),
                        SizedBox(width: 7),
                        Text(
                          'OTP Terkirim',
                          style: TextStyle(
                            color: kostaraNavy,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Cek WhatsApp.',
                    style: TextStyle(
                      color: kostaraNavy,
                      fontSize: 32,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Kode 6 digit dikirim ke ${_displayPhone(widget.phone)}',
                    style: const TextStyle(
                      color: Color(0xFF687583),
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _status,
                    style: TextStyle(
                      color: _sending ? kostaraNavy : kostaraMuted,
                      fontSize: 13,
                      height: 1.4,
                      fontWeight: _sending ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 30),
                  Semantics(
                    label: 'Masukkan 6 digit kode OTP',
                    textField: true,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: TextField(
                            key: const ValueKey('otp-input'),
                            controller: _codeController,
                            focusNode: _codeFocusNode,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6),
                            ],
                            showCursor: false,
                            style: const TextStyle(
                              color: Colors.transparent,
                              fontSize: 1,
                            ),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              counterText: '',
                            ),
                            onSubmitted: (_) => _verify(),
                          ),
                        ),
                        IgnorePointer(
                          child: Row(
                            children: List.generate(6, (index) {
                              final hasDigit = index < digits.length;
                              final isActive = index == digits.length;
                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    right: index == 5 ? 0 : 8,
                                  ),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 150),
                                    height: 58,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: kostaraCard,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: _error != null
                                            ? kostaraError
                                            : isActive &&
                                                  _codeFocusNode.hasFocus
                                            ? kostaraNavy
                                            : kostaraLine,
                                        width:
                                            isActive && _codeFocusNode.hasFocus
                                            ? 2
                                            : 1,
                                      ),
                                    ),
                                    child: Text(
                                      hasDigit ? digits[index] : '',
                                      style: const TextStyle(
                                        color: kostaraNavy,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: kostaraError,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Center(
                    child: _remainingSeconds > 0
                        ? Text(
                            'Kirim ulang kode dalam ${_remainingSeconds}s',
                            style: const TextStyle(
                              color: kostaraMuted,
                              fontSize: 13,
                            ),
                          )
                        : TextButton.icon(
                            onPressed: _sending ? null : _resend,
                            icon: _sending
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Kirim Ulang OTP'),
                          ),
                  ),
                  const SizedBox(height: 30),
                  FilledButton(
                    onPressed: _verifying || digits.length != 6
                        ? null
                        : _verify,
                    child: _verifying
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Verifikasi & Lanjut'),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward_rounded, size: 18),
                            ],
                          ),
                  ),
                  const SizedBox(height: 18),
                  const Center(
                    child: Text(
                      'Jangan bagikan kode ini kepada siapa pun.',
                      style: TextStyle(color: kostaraMuted, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
