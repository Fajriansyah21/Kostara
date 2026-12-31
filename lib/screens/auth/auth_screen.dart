import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/supabase_config.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/kostara_arc_decorator.dart';
import '../../widgets/kostara_bento_card.dart';
import '../../widgets/kostara_header.dart';
import '../../widgets/kostara_pill_button.dart';

// Layar autentikasi terpadu multi-role (Masuk & Daftar untuk Penyewa maupun Admin)
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  // Kunci validasi untuk formulir masuk dan daftar
  final _formKey = GlobalKey<FormState>();

  // Pengendali input formulir tanpa nilai awal hardcoded
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _noHpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _kodeAdminController = TextEditingController();

  // Mode aktif: false untuk Masuk, true untuk Daftar
  bool _isRegisterMode = false;

  // Peran yang dipilih saat mode Daftar ('penyewa' atau 'admin')
  String _selectedRole = 'penyewa';

  // Status visibilitas teks kata sandi dan kode registrasi admin
  bool _obscurePassword = true;
  bool _obscureKodeAdmin = true;

  @override
  void dispose() {
    // Membersihkan seluruh pengendali teks agar tidak terjadi kebocoran memori
    _namaController.dispose();
    _emailController.dispose();
    _noHpController.dispose();
    _passwordController.dispose();
    _kodeAdminController.dispose();
    super.dispose();
  }

  // Berpindah antara mode Masuk dan Daftar sekaligus mereset pesan status
  void _switchMode(bool isRegister) {
    if (_isRegisterMode == isRegister) return;
    setState(() {
      _isRegisterMode = isRegister;
    });
    context.read<AuthProvider>().clearMessages();
  }

  // Mengubah pilihan peran pada mode Daftar ('penyewa' atau 'admin')
  void _selectRole(String role) {
    if (_selectedRole == role) return;
    setState(() {
      _selectedRole = role;
      if (role != 'admin') {
        _kodeAdminController.clear();
      }
    });
  }

  // Menangani pengiriman formulir masuk atau daftar ke AuthProvider
  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final auth = context.read<AuthProvider>();
    if (_isRegisterMode) {
      final success = await auth.register(
        namaLengkap: _namaController.text,
        email: _emailController.text,
        noHp: _noHpController.text,
        password: _passwordController.text,
        role: _selectedRole,
        kodeAdmin: _selectedRole == 'admin' ? _kodeAdminController.text : null,
      );

      // Bila pendaftaran memerlukan verifikasi email, arahkan kembali ke mode Masuk
      if (success && !auth.isLoggedIn && mounted) {
        setState(() {
          _isRegisterMode = false;
          _passwordController.clear();
          _kodeAdminController.clear();
        });
      }
      return;
    }

    await auth.login(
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
              // Dekorasi lengkungan tipis di bagian atas layar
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
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Identitas merek Kostara dan badge portal
                        _buildBrandHeader(textTheme),
                        const SizedBox(height: KostaraSpacing.xl),

                        // Judul editorial dua warna sesuai mode aktif
                        KostaraTwoToneTitle(
                          firstText: _isRegisterMode ? 'GABUNG' : 'HUNIAN',
                          secondText: _isRegisterMode ? 'KOSTARA.' : 'TERATUR.',
                          fontSize: 32,
                          stackLines: true,
                        ),
                        const SizedBox(height: KostaraSpacing.sm),
                        Text(
                          _isRegisterMode
                              ? 'Buat akun baru untuk mengelola kontrakan atau mengakses hunian Anda.'
                              : 'Masuk dengan akun Kostara untuk mengelola unit, kontrak, tagihan, dan laporan.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: KostaraColors.onSurfaceMuted,
                          ),
                        ),
                        const SizedBox(height: KostaraSpacing.lg),

                        // Banner peringatan kalem jika konfigurasi Supabase belum disuntikkan
                        if (!SupabaseConfig.isConfigured) ...[
                          _buildConfigBanner(textTheme),
                          const SizedBox(height: KostaraSpacing.md),
                        ],

                        // Kartu utama formulir autentikasi bergaya Bento
                        BentoCard(
                          tone: BentoTone.light,
                          radius: KostaraRadius.xl,
                          padding: const EdgeInsets.all(KostaraSpacing.xl),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Toggle pill terpisah untuk berpindah antara Masuk dan Daftar
                                _buildModeToggle(textTheme),
                                const SizedBox(height: KostaraSpacing.lg),

                                // Banner pesan kesalahan bila proses autentikasi gagal
                                if (auth.errorMessage != null &&
                                    SupabaseConfig.isConfigured) ...[
                                  _buildStatusBanner(
                                    message: auth.errorMessage!,
                                    icon: Icons.error_outline_rounded,
                                    color: KostaraColors.error,
                                    textTheme: textTheme,
                                  ),
                                  const SizedBox(height: KostaraSpacing.lg),
                                ],

                                // Banner informasi sukses misalnya setelah pendaftaran berhasil
                                if (auth.infoMessage != null) ...[
                                  _buildStatusBanner(
                                    message: auth.infoMessage!,
                                    icon: Icons.check_circle_outline_rounded,
                                    color: KostaraColors.deepOcean,
                                    textTheme: textTheme,
                                  ),
                                  const SizedBox(height: KostaraSpacing.lg),
                                ],

                                // Kolom tambahan khusus mode Daftar
                                if (_isRegisterMode) ...[
                                  _buildRoleSelector(textTheme),
                                  const SizedBox(height: KostaraSpacing.lg),
                                  TextFormField(
                                    controller: _namaController,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      labelText: 'Nama Lengkap',
                                      hintText: 'Masukkan nama lengkap',
                                      prefixIcon: Icon(
                                        Icons.person_outline_rounded,
                                        color: KostaraColors.deepOcean,
                                      ),
                                    ),
                                    validator: (value) {
                                      // Validasi nama lengkap wajib diisi
                                      if ((value?.trim() ?? '').isEmpty) {
                                        return 'Nama lengkap wajib diisi.';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: KostaraSpacing.md),
                                  TextFormField(
                                    controller: _noHpController,
                                    keyboardType: TextInputType.phone,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      labelText: 'No. WhatsApp',
                                      hintText: '081234567890',
                                      prefixIcon: Icon(
                                        Icons.phone_outlined,
                                        color: KostaraColors.deepOcean,
                                      ),
                                    ),
                                    validator: (value) {
                                      // Validasi nomor WhatsApp minimal 9 digit
                                      final text = value?.trim() ?? '';
                                      if (text.isEmpty) {
                                        return 'Nomor WhatsApp wajib diisi.';
                                      }
                                      if (text.length < 9) {
                                        return 'Nomor WhatsApp tidak valid.';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: KostaraSpacing.md),
                                ],

                                // Input alamat email untuk Masuk dan Daftar
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: 'Email',
                                    hintText: 'nama@email.com',
                                    prefixIcon: Icon(
                                      Icons.email_outlined,
                                      color: KostaraColors.deepOcean,
                                    ),
                                  ),
                                  validator: (value) {
                                    // Validasi format dasar email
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
                                const SizedBox(height: KostaraSpacing.md),

                                // Input kata sandi dengan tombol tampil/sembunyikan
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  textInputAction:
                                      _isRegisterMode &&
                                          _selectedRole == 'admin'
                                      ? TextInputAction.next
                                      : TextInputAction.done,
                                  onFieldSubmitted: (_) {
                                    if (!auth.isLoading &&
                                        !(_isRegisterMode &&
                                            _selectedRole == 'admin')) {
                                      _submit();
                                    }
                                  },
                                  decoration: InputDecoration(
                                    labelText: 'Kata Sandi',
                                    hintText: 'Minimal 6 karakter',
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
                                    // Validasi kata sandi minimal 6 karakter
                                    if (value == null || value.isEmpty) {
                                      return 'Kata sandi wajib diisi.';
                                    }
                                    if (value.length < 6) {
                                      return 'Kata sandi minimal 6 karakter.';
                                    }
                                    return null;
                                  },
                                ),

                                // Kolom tambahan khusus pendaftaran peran Admin
                                if (_isRegisterMode &&
                                    _selectedRole == 'admin') ...[
                                  const SizedBox(height: KostaraSpacing.md),
                                  TextFormField(
                                    controller: _kodeAdminController,
                                    obscureText: _obscureKodeAdmin,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) {
                                      if (!auth.isLoading) {
                                        _submit();
                                      }
                                    },
                                    decoration: InputDecoration(
                                      labelText: 'Kode Registrasi Admin',
                                      hintText: 'Masukkan kode pengelola',
                                      helperText:
                                          'Masukkan kode pengelola Kostara',
                                      prefixIcon: const Icon(
                                        Icons.key_outlined,
                                        color: KostaraColors.deepOcean,
                                      ),
                                      suffixIcon: IconButton(
                                        tooltip: _obscureKodeAdmin
                                            ? 'Tampilkan kode'
                                            : 'Sembunyikan kode',
                                        icon: Icon(
                                          _obscureKodeAdmin
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          color: KostaraColors.onSurfaceMuted,
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            _obscureKodeAdmin =
                                                !_obscureKodeAdmin;
                                          });
                                        },
                                      ),
                                    ),
                                    validator: (value) {
                                      // Validasi kode registrasi admin wajib diisi saat peran Admin dipilih
                                      if (_isRegisterMode &&
                                          _selectedRole == 'admin' &&
                                          (value?.trim() ?? '').isEmpty) {
                                        return 'Kode registrasi admin wajib diisi.';
                                      }
                                      return null;
                                    },
                                  ),
                                ],

                                const SizedBox(height: KostaraSpacing.xl),

                                // Tombol pill utama untuk mengirim permintaan Masuk atau Daftar
                                KostaraPillButton(
                                  label: _isRegisterMode ? 'Daftar' : 'Masuk',
                                  trailingIcon: Icons.arrow_forward_rounded,
                                  isLoading: auth.isLoading,
                                  onPressed: _submit,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: KostaraSpacing.xl),

                        // Catatan footer sederhana
                        Text(
                          'Kostara • Hunian & Pengelolaan Terpadu',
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

  // Pembuatan baris logo merek Kostara dan badge portal
  Widget _buildBrandHeader(TextTheme textTheme) {
    return Wrap(
      spacing: KostaraSpacing.sm,
      runSpacing: KostaraSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: KostaraColors.deepOcean,
            borderRadius: BorderRadius.circular(KostaraRadius.sm + 4),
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: KostaraColors.sandyBeige.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(KostaraRadius.full),
          ),
          child: Text(
            'KONTRAKAN & SEWA',
            style: KostaraTextStyles.mono(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: KostaraColors.deepOcean,
              letterSpacing: 0.8,
            ),
          ),
        ),
      ],
    );
  }

  // Pembuatan segmented pill toggle untuk berpindah antara Masuk dan Daftar
  Widget _buildModeToggle(TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: KostaraColors.warmIvory,
        borderRadius: BorderRadius.circular(KostaraRadius.full),
        border: Border.all(
          color: KostaraColors.softTaupe.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentPill(
              label: 'Masuk',
              selected: !_isRegisterMode,
              onTap: () => _switchMode(false),
              textTheme: textTheme,
            ),
          ),
          Expanded(
            child: _SegmentPill(
              label: 'Daftar',
              selected: _isRegisterMode,
              onTap: () => _switchMode(true),
              textTheme: textTheme,
            ),
          ),
        ],
      ),
    );
  }

  // Pembuatan pilihan peran Penyewa atau Admin pada formulir Daftar
  Widget _buildRoleSelector(TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Daftar sebagai',
          style: textTheme.labelLarge?.copyWith(
            color: KostaraColors.deepOcean,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: KostaraSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _RoleChoicePill(
                label: 'Penyewa',
                icon: Icons.person_outline_rounded,
                selected: _selectedRole == 'penyewa',
                onTap: () => _selectRole('penyewa'),
              ),
            ),
            const SizedBox(width: KostaraSpacing.sm),
            Expanded(
              child: _RoleChoicePill(
                label: 'Admin',
                icon: Icons.admin_panel_settings_outlined,
                selected: _selectedRole == 'admin',
                onTap: () => _selectRole('admin'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Banner peringatan kalem saat SUPABASE_URL atau SUPABASE_ANON_KEY belum diisi lewat --dart-define
  Widget _buildConfigBanner(TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.all(KostaraSpacing.md),
      decoration: BoxDecoration(
        color: KostaraColors.sandyBeige.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(KostaraRadius.base),
        border: Border.all(
          color: KostaraColors.softTaupe.withValues(alpha: 0.8),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: KostaraColors.deepOcean,
          ),
          const SizedBox(width: KostaraSpacing.sm),
          Expanded(
            child: Text(
              'Koneksi Supabase belum aktif. Jalankan aplikasi dengan --dart-define untuk SUPABASE_URL dan SUPABASE_ANON_KEY.',
              style: textTheme.bodySmall?.copyWith(
                color: KostaraColors.deepOcean,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Pembuatan banner pesan status (error atau informasi) di dalam kartu formulir
  Widget _buildStatusBanner({
    required String message,
    required IconData icon,
    required Color color,
    required TextTheme textTheme,
  }) {
    return Container(
      padding: const EdgeInsets.all(KostaraSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(KostaraRadius.base),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: KostaraSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: textTheme.bodySmall?.copyWith(color: color, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

// Komponen tombol segmen pill untuk toggle Masuk / Daftar
class _SegmentPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final TextTheme textTheme;

  const _SegmentPill({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.textTheme,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(KostaraRadius.full),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? KostaraColors.deepOcean : Colors.transparent,
            borderRadius: BorderRadius.circular(KostaraRadius.full),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: textTheme.labelLarge?.copyWith(
              color: selected
                  ? KostaraColors.warmIvory
                  : KostaraColors.onSurfaceMuted,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

// Komponen pill pemilih peran Penyewa atau Admin
class _RoleChoicePill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RoleChoicePill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = selected
        ? KostaraColors.deepOcean
        : KostaraColors.warmIvory;
    final fgColor = selected
        ? KostaraColors.warmIvory
        : KostaraColors.deepOcean;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(KostaraRadius.full),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(KostaraRadius.full),
            border: Border.all(
              color: selected
                  ? KostaraColors.deepOcean
                  : KostaraColors.softTaupe.withValues(alpha: 0.75),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: fgColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: fgColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
