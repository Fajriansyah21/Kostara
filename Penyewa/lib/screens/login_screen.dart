import 'package:material_ui/material_ui.dart';

import '../core/app_config.dart';
import '../models/auth_models.dart';
import '../providers/login_provider.dart';
import '../services/auth_repository.dart';
import '../widgets/login_form.dart';
import 'home_screen.dart';
import 'verifikasi_otp_screen.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.authRepository, this.sessionStore});

  final AuthRepository? authRepository;
  final SessionStore? sessionStore;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final LoginProvider _provider = LoginProvider(widget.authRepository);
  final _contactController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _provider.dispose();
    _contactController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showTenantInfo(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  Future<void> _login() async {
    final session = await _provider.login(
      emailOrPhone: _contactController.text,
      password: _passwordController.text,
    );
    if (session == null || !mounted) return;
    await widget.sessionStore?.save(session);
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => HomePage(
          session: session,
          authRepository: widget.authRepository!,
          sessionStore: widget.sessionStore,
          loginBuilder: (_) => LoginPage(
            authRepository: widget.authRepository,
            sessionStore: widget.sessionStore,
          ),
        ),
      ),
    );
  }

  Future<void> _requestOtp() async {
    final otpRequest = await _provider.requestOtp(
      noHp: _contactController.text,
      password: _passwordController.text,
    );
    if (otpRequest == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VerifikasiOtpPage(
          phone: otpRequest.phone,
          otpRequest: otpRequest,
          authRepository: widget.authRepository!,
          sessionStore: widget.sessionStore,
          loginBuilder: (_) => LoginPage(
            authRepository: widget.authRepository,
            sessionStore: widget.sessionStore,
          ),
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
        child: Stack(
          children: [
            const Positioned(top: -90, right: -70, child: _Arc(size: 210)),
            const Positioned(top: -50, right: -30, child: _Arc(size: 145)),
            SingleChildScrollView(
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
                    key: const ValueKey('login-content'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: kostaraNavy,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Text(
                              'K',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 11),
                          const Text(
                            'KOSTARA',
                            style: TextStyle(
                              color: kostaraNavy,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const Spacer(),
                          const Text(
                            'PENYEWA',
                            style: TextStyle(
                              color: kostaraMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 38),
                      const Text(
                        'Selamat datang,\nPenyewa Kostara',
                        style: TextStyle(
                          color: kostaraNavy,
                          fontSize: 30,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Masuk untuk melihat informasi hunian dan mengelola kebutuhan kos Anda.',
                        style: TextStyle(
                          color: kostaraBodyText,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 28),
                      ListenableBuilder(
                        listenable: _provider,
                        builder: (context, _) => LoginForm(
                          contactController: _contactController,
                          passwordController: _passwordController,
                          loading: _provider.loading,
                          error: _provider.error,
                          onLogin: _login,
                          onRequestOtp: _requestOtp,
                          onForgotPassword: () => _showTenantInfo(
                            'Lupa kata sandi?',
                            'Hubungi pengelola kos untuk membantu memulihkan akses akun Anda.',
                          ),
                          onRegister: () => _showTenantInfo(
                            'Daftar sebagai penyewa',
                            'Untuk membuat akun penyewa, hubungi pengelola kos dan minta tautan atau undangan pendaftaran Kostara.',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Arc extends StatelessWidget {
  const _Arc({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: kostaraLine, width: 18),
        ),
      ),
    );
  }
}
