import 'package:material_ui/material_ui.dart';

import '../core/app_config.dart';
import '../core/validators.dart';
import '../models/auth_models.dart';
import '../providers/otp_provider.dart';
import '../services/auth_repository.dart';
import '../widgets/otp_digit_input.dart';
import '../widgets/resend_otp_button.dart';
import 'home_screen.dart';

class VerifikasiOtpPage extends StatefulWidget {
  const VerifikasiOtpPage({
    super.key,
    required this.phone,
    required this.otpRequest,
    required this.authRepository,
    this.sessionStore,
    this.loginBuilder,
    this.codeController,
    this.autoVerify = true,
  });

  final String phone;
  final OtpRequest otpRequest;
  final AuthRepository authRepository;
  final SessionStore? sessionStore;
  final LoginPageBuilder? loginBuilder;
  final TextEditingController? codeController;
  final bool autoVerify;

  @override
  State<VerifikasiOtpPage> createState() => _VerifikasiOtpPageState();
}

class _VerifikasiOtpPageState extends State<VerifikasiOtpPage> {
  late final OtpProvider _provider = OtpProvider(
    repository: widget.authRepository,
    phone: widget.phone,
    sessionStore: widget.sessionStore,
    initialRequest: widget.otpRequest,
  );
  late final TextEditingController _codeController =
      widget.codeController ??
      TextEditingController(text: widget.otpRequest.otpDebug ?? '');
  late final bool _ownsCodeController = widget.codeController == null;
  final _codeFocusNode = FocusNode();
  bool _autoVerifyStarted = false;

  @override
  void initState() {
    super.initState();
    _codeController.addListener(_syncCodeToProvider);
    _provider.addListener(_syncProviderToCode);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _autoVerifyStarted || !widget.autoVerify) return;
      if (_provider.code.length == otpLength) {
        _autoVerifyStarted = true;
        _verify();
      }
    });
  }

  @override
  void dispose() {
    _codeController.removeListener(_syncCodeToProvider);
    _provider.removeListener(_syncProviderToCode);
    if (_ownsCodeController) _codeController.dispose();
    _codeFocusNode.dispose();
    _provider.dispose();
    super.dispose();
  }

  void _syncCodeToProvider() {
    if (_provider.code != _codeController.text) {
      _provider.updateCode(_codeController.text);
    }
    _maybeAutoVerify();
  }

  void _syncProviderToCode() {
    if (_codeController.text != _provider.code) {
      _codeController.value = TextEditingValue(
        text: _provider.code,
        selection: TextSelection.collapsed(offset: _provider.code.length),
      );
    }
    _maybeAutoVerify();
  }

  void _maybeAutoVerify() {
    if (_provider.code.length < otpLength) {
      _autoVerifyStarted = false;
      return;
    }
    if (!widget.autoVerify || _autoVerifyStarted || _provider.verifying) return;
    _autoVerifyStarted = true;
    _verify();
  }

  Future<void> _verify() async {
    final session = await _provider.verify();
    if (session == null || !mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => HomePage(
          session: session,
          authRepository: widget.authRepository,
          sessionStore: widget.sessionStore,
          loginBuilder: widget.loginBuilder,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
              child: ListenableBuilder(
                listenable: _provider,
                builder: (context, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(
                      tooltip: 'Kembali ke login',
                      onPressed: _provider.verifying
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
                      'Kode 6 digit dikirim ke ${displayPhone(widget.phone)}',
                      style: const TextStyle(
                        color: kostaraBodyText,
                        fontSize: 15,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _provider.status,
                      style: TextStyle(
                        color: _provider.sending ? kostaraNavy : kostaraMuted,
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: _provider.sending
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 30),
                    OtpDigitInput(
                      controller: _codeController,
                      focusNode: _codeFocusNode,
                      error: _provider.error != null,
                      onSubmitted: _verify,
                    ),
                    if (_provider.error != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _provider.error!,
                        style: const TextStyle(
                          color: kostaraError,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Center(
                      child: ResendOtpButton(
                        remainingSeconds: _provider.remainingSeconds,
                        sending: _provider.sending,
                        onResend: _provider.resend,
                      ),
                    ),
                    const SizedBox(height: 30),
                    FilledButton(
                      onPressed: _provider.canVerify ? _verify : null,
                      child: _provider.verifying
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
      ),
    );
  }
}
