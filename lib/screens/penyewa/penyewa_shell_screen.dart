import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/kostara_bento_card.dart';
import '../../widgets/kostara_floating_navbar.dart';
import '../../widgets/kostara_header.dart';
import '../../widgets/kostara_pill_button.dart';

// Kerangka awal navigasi utama untuk akun Penyewa dengan 4 tab Editorial Bento
class PenyewaShellScreen extends StatefulWidget {
  const PenyewaShellScreen({super.key});

  @override
  State<PenyewaShellScreen> createState() => _PenyewaShellScreenState();
}

class _PenyewaShellScreenState extends State<PenyewaShellScreen> {
  // Jarak aman bawah agar konten tidak tertutup navbar melayang
  static const double _navbarBottomSpace = 108;

  // Indeks tab aktif pada navigasi bawah penyewa
  int _currentIndex = 0;

  // Daftar 4 tab navigasi utama khusus penyewa
  static const List<KostaraNavItemData> _penyewaTabs = <KostaraNavItemData>[
    KostaraNavItemData(
      label: 'Beranda',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    KostaraNavItemData(
      label: 'Kontrak',
      icon: Icons.description_outlined,
      activeIcon: Icons.description_rounded,
    ),
    KostaraNavItemData(
      label: 'Tagihan',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
    ),
    KostaraNavItemData(
      label: 'Akun',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
    ),
  ];

  // Dialog konfirmasi sebelum mengeluarkan penyewa dari sesi aktif
  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Anda perlu masuk kembali menggunakan email dan kata sandi untuk mengakses hunian.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: KostaraColors.error,
              foregroundColor: KostaraColors.onError,
              minimumSize: const Size(0, 44),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await context.read<AuthProvider>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final rawName = user?.namaLengkap.trim() ?? '';
    final namaPenyewa = rawName.isEmpty ? 'Penghuni' : rawName;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          // Tumpukan halaman yang tetap menjaga state setiap tab
          IndexedStack(
            index: _currentIndex,
            children: [
              _PenyewaHomeTab(
                namaPenyewa: namaPenyewa,
                onLogout: _confirmLogout,
              ),
              const _PenyewaPlaceholderTab(
                eyebrow: 'KONTRAK',
                firstTitle: 'DETAIL',
                secondTitle: 'HUNIAN.',
                icon: Icons.description_outlined,
                cardTitle: 'Kontrak Sewa',
                description:
                    'Ringkasan kontrak aktif, masa sewa, dan dokumen perjanjian akan tampil di sini.',
              ),
              const _PenyewaPlaceholderTab(
                eyebrow: 'TAGIHAN',
                firstTitle: 'RIWAYAT',
                secondTitle: 'PEMBAYARAN.',
                icon: Icons.receipt_long_outlined,
                cardTitle: 'Tagihan & Kuitansi',
                description:
                    'Daftar tagihan sewa, iuran bulanan, dan bukti pembayaran akan tampil di sini.',
              ),
              _PenyewaAccountTab(
                namaPenyewa: namaPenyewa,
                email: user?.email,
                noHp: user?.noHp,
                onLogout: _confirmLogout,
              ),
            ],
          ),

          // Navbar melayang 4 tab khusus peran penyewa
          Positioned(
            left: KostaraSpacing.lg,
            right: KostaraSpacing.lg,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: KostaraSpacing.md),
                child: KostaraFloatingNavbar(
                  currentIndex: _currentIndex,
                  onTap: (index) {
                    setState(() {
                      _currentIndex = index;
                    });
                  },
                  items: _penyewaTabs,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Halaman Beranda awal penyewa bergaya Editorial Bento
class _PenyewaHomeTab extends StatelessWidget {
  final String namaPenyewa;
  final VoidCallback onLogout;

  const _PenyewaHomeTab({required this.namaPenyewa, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return KostaraHeaderBackdrop(
      washHeight: 300,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            KostaraSpacing.page,
            KostaraSpacing.lg,
            KostaraSpacing.page,
            _PenyewaShellScreenState._navbarBottomSpace,
          ),
          children: [
            // Baris atas berisi badge peran dan tombol keluar cepat
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: KostaraColors.deepOcean,
                    borderRadius: BorderRadius.circular(KostaraRadius.full),
                  ),
                  child: Text(
                    'PENYEWA',
                    style: KostaraTextStyles.mono(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: KostaraColors.warmIvory,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const Spacer(),
                KostaraCircleIconButton(
                  icon: Icons.logout_rounded,
                  tooltip: 'Keluar',
                  onPressed: onLogout,
                ),
              ],
            ),
            const SizedBox(height: KostaraSpacing.lg),

            // Judul sapaan dua warna untuk penyewa
            KostaraTwoToneTitle(
              firstText: 'HALO,',
              secondText: '$namaPenyewa.',
              fontSize: 30,
              stackLines: true,
            ),
            const SizedBox(height: KostaraSpacing.sm),
            Text(
              'Selamat datang di ruang penghuni Kostara.',
              style: textTheme.bodyMedium?.copyWith(
                color: KostaraColors.onSurfaceMuted,
              ),
            ),
            const SizedBox(height: KostaraSpacing.xl),

            // Kartu utama informasi ketersediaan fitur tahap berikutnya
            BentoCard(
              tone: BentoTone.warm,
              radius: KostaraRadius.lg,
              padding: const EdgeInsets.all(KostaraSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: KostaraColors.surfaceCard.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(KostaraRadius.sm + 4),
                    ),
                    child: const Icon(
                      Icons.home_work_outlined,
                      color: KostaraColors.deepOcean,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: KostaraSpacing.md),
                  Text('Katalog & Beranda', style: textTheme.titleMedium),
                  const SizedBox(height: KostaraSpacing.xs),
                  Text(
                    'Segera tersedia',
                    style: KostaraTextStyles.mono(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: KostaraColors.deepOcean,
                    ),
                  ),
                  const SizedBox(height: KostaraSpacing.sm),
                  Text(
                    'Fitur pengajuan sewa, katalog kamar kosong, pengumuman, dan laporan kerusakan sedang disiapkan.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: KostaraColors.onSurfaceMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: KostaraSpacing.md),

            // Grid dua kartu ringkas bergaya Bento untuk fitur utama mendatang
            Row(
              children: [
                Expanded(
                  child: BentoCard(
                    tone: BentoTone.dusty,
                    radius: KostaraRadius.md,
                    padding: const EdgeInsets.all(KostaraSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.campaign_outlined,
                          color: KostaraColors.deepOcean,
                          size: 22,
                        ),
                        const SizedBox(height: KostaraSpacing.md),
                        Text('Pengumuman', style: textTheme.labelLarge),
                        const SizedBox(height: 2),
                        Text(
                          'Segera tersedia',
                          style: textTheme.bodySmall?.copyWith(
                            color: KostaraColors.onSurfaceMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: KostaraSpacing.md),
                Expanded(
                  child: BentoCard(
                    tone: BentoTone.light,
                    radius: KostaraRadius.md,
                    padding: const EdgeInsets.all(KostaraSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.report_problem_outlined,
                          color: KostaraColors.deepOcean,
                          size: 22,
                        ),
                        const SizedBox(height: KostaraSpacing.md),
                        Text('Laporan', style: textTheme.labelLarge),
                        const SizedBox(height: 2),
                        Text(
                          'Segera tersedia',
                          style: textTheme.bodySmall?.copyWith(
                            color: KostaraColors.onSurfaceMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Halaman placeholder rapi untuk tab Kontrak dan Tagihan penyewa
class _PenyewaPlaceholderTab extends StatelessWidget {
  final String eyebrow;
  final String firstTitle;
  final String secondTitle;
  final IconData icon;
  final String cardTitle;
  final String description;

  const _PenyewaPlaceholderTab({
    required this.eyebrow,
    required this.firstTitle,
    required this.secondTitle,
    required this.icon,
    required this.cardTitle,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return KostaraHeaderBackdrop(
      washHeight: 280,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            KostaraSpacing.page,
            KostaraSpacing.lg,
            KostaraSpacing.page,
            _PenyewaShellScreenState._navbarBottomSpace,
          ),
          children: [
            KostaraTwoToneTitle(
              eyebrow: eyebrow,
              firstText: firstTitle,
              secondText: secondTitle,
              fontSize: 28,
              stackLines: true,
            ),
            const SizedBox(height: KostaraSpacing.xl),
            KostaraStateView.empty(
              icon: icon,
              title: '$cardTitle — Segera tersedia',
              message: description,
            ),
          ],
        ),
      ),
    );
  }
}

// Halaman Akun penyewa yang menampilkan ringkasan profil dan tombol keluar
class _PenyewaAccountTab extends StatelessWidget {
  final String namaPenyewa;
  final String? email;
  final String? noHp;
  final VoidCallback onLogout;

  const _PenyewaAccountTab({
    required this.namaPenyewa,
    required this.email,
    required this.noHp,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return KostaraHeaderBackdrop(
      washHeight: 280,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            KostaraSpacing.page,
            KostaraSpacing.lg,
            KostaraSpacing.page,
            _PenyewaShellScreenState._navbarBottomSpace,
          ),
          children: [
            const KostaraTwoToneTitle(
              eyebrow: 'AKUN',
              firstText: 'PROFIL',
              secondText: 'PENYEWA.',
              fontSize: 28,
              stackLines: true,
            ),
            const SizedBox(height: KostaraSpacing.xl),

            // Kartu ringkasan informasi akun penyewa aktif
            BentoCard(
              tone: BentoTone.light,
              radius: KostaraRadius.lg,
              padding: const EdgeInsets.all(KostaraSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: KostaraColors.deepOcean,
                          borderRadius: BorderRadius.circular(
                            KostaraRadius.base,
                          ),
                        ),
                        child: const Icon(
                          Icons.person_rounded,
                          color: KostaraColors.warmIvory,
                        ),
                      ),
                      const SizedBox(width: KostaraSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(namaPenyewa, style: textTheme.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              'Akun Penyewa',
                              style: KostaraTextStyles.mono(
                                fontSize: 11,
                                color: KostaraColors.dustyBlue,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: KostaraSpacing.lg),
                  const Divider(height: 1),
                  const SizedBox(height: KostaraSpacing.md),
                  _AccountInfoRow(
                    label: 'Email',
                    value: (email ?? '').isEmpty ? '-' : email!,
                  ),
                  const SizedBox(height: KostaraSpacing.sm),
                  _AccountInfoRow(
                    label: 'No. WhatsApp',
                    value: (noHp ?? '').isEmpty ? '-' : noHp!,
                  ),
                ],
              ),
            ),
            const SizedBox(height: KostaraSpacing.lg),

            // Tombol keluar dari akun penyewa
            KostaraPillButton(
              label: 'Keluar dari Akun',
              icon: Icons.logout_rounded,
              outlined: true,
              onPressed: onLogout,
            ),
          ],
        ),
      ),
    );
  }
}

// Baris label-nilai ringkas pada kartu profil penyewa
class _AccountInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _AccountInfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: KostaraColors.onSurfaceMuted,
            ),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
