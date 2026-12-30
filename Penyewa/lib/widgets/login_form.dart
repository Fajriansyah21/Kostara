import 'package:material_ui/material_ui.dart';

import '../core/app_config.dart';
import '../core/validators.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({
    super.key,
    required this.contactController,
    required this.passwordController,
    required this.loading,
    required this.error,
    required this.onLogin,
    required this.onRequestOtp,
    required this.onForgotPassword,
    required this.onRegister,
  });

  final TextEditingController contactController;
  final TextEditingController passwordController;
  final bool loading;
  final String? error;
  final VoidCallback onLogin;
  final VoidCallback onRequestOtp;
  final VoidCallback onForgotPassword;
  final VoidCallback onRegister;

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: kostaraCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: kostaraLine),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120D2438),
            blurRadius: 22,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masuk ke akun Anda',
              style: TextStyle(
                color: kostaraNavy,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Gunakan email atau nomor WhatsApp terdaftar.',
              style: TextStyle(color: kostaraMuted, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 23),
            const Text(
              'Email atau Nomor WhatsApp',
              style: TextStyle(
                color: kostaraNavy,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: widget.contactController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              validator: validateContact,
              decoration: const InputDecoration(
                hintText: 'nama@email.com atau 08xx',
                prefixIcon: Icon(Icons.alternate_email_rounded, size: 20),
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Kata Sandi',
                    style: TextStyle(
                      color: kostaraNavy,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  key: const ValueKey('forgot-password'),
                  onPressed: widget.onForgotPassword,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(44, 44),
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  child: const Text('Lupa sandi?'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            TextFormField(
              key: const ValueKey('password-field'),
              controller: widget.passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submitLogin(),
              validator: validatePassword,
              decoration: InputDecoration(
                hintText: 'Masukkan kata sandi',
                prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword
                      ? 'Tampilkan kata sandi'
                      : 'Sembunyikan kata sandi',
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
            if (widget.error != null) ...[
              const SizedBox(height: 14),
              Text(
                widget.error!,
                style: const TextStyle(color: kostaraError, fontSize: 13),
              ),
            ],
            const SizedBox(height: 22),
            FilledButton(
              onPressed: widget.loading ? null : _submitLogin,
              child: widget.loading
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
                        Text('Masuk'),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: widget.loading ? null : _submitOtp,
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
              label: Text(
                widget.loading
                    ? 'Mengirim kode OTP...'
                    : 'Masuk dengan OTP WhatsApp',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: kostaraNavy,
                minimumSize: const Size.fromHeight(52),
                side: const BorderSide(color: kostaraLine),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Belum punya akun? ',
                    style: TextStyle(color: kostaraBodyText, fontSize: 14),
                  ),
                  TextButton(
                    onPressed: widget.onRegister,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      minimumSize: const Size(44, 44),
                    ),
                    child: const Text('Daftar'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Center(
              child: Text(
                'Dengan melanjutkan, Anda menyetujui Ketentuan Layanan Kostara.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: kostaraMuted,
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _submitLogin() {
    if (_formKey.currentState!.validate()) widget.onLogin();
  }

  void _submitOtp() {
    if (!_formKey.currentState!.validate()) return;
    final phoneError = validateWhatsApp(widget.contactController.text);
    if (phoneError != null) return;
    widget.onRequestOtp();
  }
}
