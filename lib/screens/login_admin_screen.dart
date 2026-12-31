import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/kostara_arc_decorator.dart';
import '../widgets/kostara_bento_card.dart';
import '../widgets/kostara_header.dart';
import '../widgets/kostara_pill_button.dart';

class LoginAdminScreen extends StatefulWidget {
  const LoginAdminScreen({super.key});

  @override
  State<LoginAdminScreen> createState() => _LoginAdminScreenState();
}

class _LoginAdminScreenState extends State<LoginAdminScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Memanggil proses masuk melalui AuthProvider dengan parameter bernama
    await context.read<AuthProvider>().login(
      email: _emailController.text,
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: KostaraHeaderBackdrop(
        washHeight: 340,
        child: SafeArea(
          child: Stack(
            children: [
              const Positioned(
                top: 24,
                left: 0,
                right: 0,
                child: KostaraArcDecoration(
                  height: 120,
                  color: KostaraColors.softTaupe,
                ),
              ),
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: KostaraSpacing.page,
                    vertical: KostaraSpacing.xl,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Brand mark + pill badge (tanpa fitur daftar)
                        Wrap(
                          spacing: KostaraSpacing.sm,
                          runSpacing: KostaraSpacing.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: KostaraColors.deepOcean,
                                borderRadius: BorderRadius.circular(
                                  KostaraRadius.sm + 4,
                                ),
                              ),
                              child: const Icon(
                                Icons.apartment_rounded,
                                color: KostaraColors.warmIvory,
                                size: 20,
                              ),
                            ),
                            Text(
                              'KOSTARA',
                              style: textTheme.titleMedium?.copyWith(
                                color: KostaraColors.deepOcean,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: KostaraColors.deepOcean,
                                borderRadius: BorderRadius.circular(
                                  KostaraRadius.full,
                                ),
                              ),
                              child: Text(
                                'PORTAL PEMILIK',
                                style: KostaraTextStyles.mono(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: KostaraColors.warmIvory,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: KostaraSpacing.xl),

                        // Two-tone editorial headline
                        const KostaraTwoToneTitle(
                          firstText: 'KELOLA',
                          secondText: 'KONTRAKAN.',
                          fontSize: 32,
                          stackLines: true,
                        ),
                        const SizedBox(height: KostaraSpacing.sm),
                        Text(
                          'Masuk menggunakan akun pengelola kontrakan untuk memantau unit, arus kas, dan laporan penghuni.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: KostaraColors.onSurfaceMuted,
                          ),
                        ),
                        const SizedBox(height: KostaraSpacing.xl),

                        // Form card (radius 28px)
                        BentoCard(
                          tone: BentoTone.light,
                          radius: KostaraRadius.xl,
                          padding: const EdgeInsets.all(KostaraSpacing.xl),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (auth.errorMessage != null) ...[
                                  Container(
                                    padding: const EdgeInsets.all(
                                      KostaraSpacing.md,
                                    ),
                                    decoration: BoxDecoration(
                                      color: KostaraColors.error.withValues(
                                        alpha: 0.10,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        KostaraRadius.base,
                                      ),
                                      border: Border.all(
                                        color: KostaraColors.error.withValues(
                                          alpha: 0.30,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Icon(
                                          Icons.error_outline_rounded,
                                          size: 18,
                                          color: KostaraColors.error,
                                        ),
                                        const SizedBox(
                                          width: KostaraSpacing.sm,
                                        ),
                                        Expanded(
                                          child: Text(
                                            auth.errorMessage!,
                                            style: textTheme.bodySmall
                                                ?.copyWith(
                                                  color: KostaraColors.error,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: KostaraSpacing.lg),
                                ],
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: 'Email Admin',
                                    hintText: 'admin@kostara.local',
                                    prefixIcon: Icon(
                                      Icons.email_outlined,
                                      color: KostaraColors.deepOcean,
                                    ),
                                  ),
                                  validator: (value) {
                                    final text = value?.trim() ?? '';
                                    if (text.isEmpty) {
                                      return 'Email wajib diisi.';
                                    }
                                    if (!text.contains('@')) {
                                      return 'Format email tidak valid.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: KostaraSpacing.lg),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) {
                                    if (!auth.isLoading) {
                                      _submit();
                                    }
                                  },
                                  decoration: InputDecoration(
                                    labelText: 'Kata Sandi',
                                    prefixIcon: const Icon(
                                      Icons.lock_outline_rounded,
                                      color: KostaraColors.deepOcean,
                                    ),
                                    suffixIcon: IconButton(
                                      tooltip: _obscurePassword
                                          ? 'Tampilkan sandi'
                                          : 'Sembunyikan sandi',
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        color: KostaraColors.onSurfaceMuted,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _obscurePassword = !_obscurePassword;
                                        });
                                      },
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Kata sandi wajib diisi.';
                                    }
                                    if (value.length < 6) {
                                      return 'Kata sandi minimal 6 karakter.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: KostaraSpacing.md),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.info_outline_rounded,
                                      size: 15,
                                      color: KostaraColors.onSurfaceMuted,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'Akun pengelola dibuat khusus oleh sistem',
                                        style: textTheme.bodySmall,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: KostaraSpacing.xl),
                                KostaraPillButton(
                                  label: 'MASUK',
                                  trailingIcon: Icons.arrow_forward_rounded,
                                  isLoading: auth.isLoading,
                                  onPressed: _submit,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: KostaraSpacing.xl),

                        // Footer note
                        Text(
                          'Akses Terbatas • Pemilik & Pengelola',
                          textAlign: TextAlign.center,
                          style: KostaraTextStyles.mono(
                            fontSize: 11,
                            color: KostaraColors.softTaupe,
                            letterSpacing: 0.4,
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
      ),
    );
  }
}
