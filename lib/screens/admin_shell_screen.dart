import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/keuangan_provider.dart';
import '../providers/komplain_pengumuman_provider.dart';
import '../providers/penghuni_provider.dart';
import '../widgets/kostara_bento_card.dart';
import '../widgets/kostara_floating_navbar.dart';
import '../widgets/kostara_pill_button.dart';
import 'dashboard_admin_screen.dart';
import 'unit/manajemen_unit_screen.dart';
import 'penghuni/daftar_penghuni_screen.dart';
import 'keuangan/keuangan_screen.dart';
import 'komplain/manajemen_komplain_screen.dart';
import 'pengumuman/kelola_pengumuman_screen.dart';

class AdminShellScreen extends StatefulWidget {
  const AdminShellScreen({super.key});

  @override
  State<AdminShellScreen> createState() => _AdminShellScreenState();
}

class _AdminShellScreenState extends State<AdminShellScreen> {
  static const double _navbarBottomSpace = 108;

  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PenghuniProvider>().fetchAll();
      context.read<KeuanganProvider>().fetchKeuangan();
    });
  }

  void _handleNavTap(int index) {
    if (index == 4) {
      final komplainPengumuman = context.read<KomplainPengumumanProvider>();
      final dashboard = context.read<DashboardProvider>().dashboard;
      final komplainAktif = komplainPengumuman.komplainList.isNotEmpty
          ? komplainPengumuman.jumlahKomplainAktif
          : (dashboard?.komplainAktif ?? 0);
      _showLainnyaSheet(komplainAktif: komplainAktif);
      return;
    }
    setState(() {
      _currentIndex = index;
    });
  }

  void _openKeuangan(int sectionIndex) {
    setState(() {
      _currentIndex = 3;
    });
  }


  void _openKomplain() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ManajemenKomplainScreen()),
    );
  }

  void _openPengumuman() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const KelolaPengumumanScreen()),
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun Admin?'),
        content: const Text(
          'Anda perlu memasukkan email dan kata sandi kembali untuk masuk.',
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

    if (confirmed != true || !mounted) {
      return;
    }

    context.read<DashboardProvider>().clear();
    await context.read<AuthProvider>().logout();
  }

  void _showLainnyaSheet({required int komplainAktif}) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: KostaraColors.warmIvory,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(KostaraRadius.xl),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              KostaraSpacing.page,
              KostaraSpacing.md,
              KostaraSpacing.page,
              KostaraSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: KostaraColors.softTaupe.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(KostaraRadius.full),
                    ),
                  ),
                ),
                const SizedBox(height: KostaraSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Menu Lainnya',
                        style: Theme.of(sheetContext).textTheme.titleMedium,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: KostaraColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(KostaraRadius.full),
                      ),
                      child: Text(
                        'ADMIN',
                        style: KostaraTextStyles.mono(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: KostaraColors.deepOcean,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: KostaraSpacing.lg),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _SheetBentoTile(
                          title: 'Komplain',
                          subtitle: 'Laporan kerusakan',
                          icon: Icons.report_problem_outlined,
                          tone: BentoTone.dusty,
                          badgeCount: komplainAktif,
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            _openKomplain();
                          },
                        ),
                      ),
                      const SizedBox(width: KostaraSpacing.md),
                      Expanded(
                        child: _SheetBentoTile(
                          title: 'Pengumuman',
                          subtitle: 'Info untuk penghuni',
                          icon: Icons.campaign_outlined,
                          tone: BentoTone.warm,
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            _openPengumuman();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: KostaraSpacing.lg),
                KostaraPillButton(
                  label: 'Keluar dari Akun',
                  icon: Icons.logout_rounded,
                  outlined: true,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _confirmLogout();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();
    final dash = dashboard.dashboard;
    final komplainPengumuman = context.watch<KomplainPengumumanProvider>();
    final penghuni = context.watch<PenghuniProvider>();
    final pendingBayar = penghuni.tagihanList.isNotEmpty
        ? penghuni.pendingPembayaranCount
        : (dashboard.dashboard?.pembayaranMenungguKonfirmasi ?? 0);
    final penghuniBadge = penghuni.pendingVerifikasiCount + pendingBayar;
    final lainnyaBadge = komplainPengumuman.komplainList.isNotEmpty
        ? komplainPengumuman.jumlahKomplainAktif
        : (dash?.komplainAktif ?? 0);

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: [
              DashboardAdminScreen(
                bottomInset: _navbarBottomSpace,
                onNavigateTab: _handleNavTap,
                onOpenKeuangan: _openKeuangan,
                onOpenKomplain: () =>
                    _openKomplain(),
                onOpenPengumuman: () =>
                    _openPengumuman(),
              ),
              ManajemenUnitScreen(bottomInset: _navbarBottomSpace),
              DaftarPenghuniScreen(bottomInset: _navbarBottomSpace),
              KeuanganScreen(bottomInset: _navbarBottomSpace),
            ],
          ),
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
                  onTap: _handleNavTap,
                  penghuniBadge: penghuniBadge,
                  lainnyaBadge: lainnyaBadge,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetBentoTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final BentoTone tone;
  final int badgeCount;
  final VoidCallback onTap;

  const _SheetBentoTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tone,
    required this.onTap,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      tone: tone,
      radius: KostaraRadius.md,
      onTap: onTap,
      padding: const EdgeInsets.all(KostaraSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: KostaraColors.surfaceCard.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(KostaraRadius.sm + 4),
                ),
                child: Icon(icon, color: KostaraColors.deepOcean, size: 20),
              ),
              const Spacer(),
              if (badgeCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: KostaraColors.error,
                    borderRadius: BorderRadius.circular(KostaraRadius.full),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: KostaraTextStyles.mono(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: KostaraColors.onError,
                    ),
                  ),
                )
              else
                const KostaraArrowCircle(
                  size: 24,
                  backgroundColor: KostaraColors.surfaceCard,
                  iconColor: KostaraColors.deepOcean,
                ),
            ],
          ),
          const SizedBox(height: KostaraSpacing.md),
          Text(
            title,
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(
            subtitle,
            style: KostaraTextStyles.mono(
              fontSize: 10,
              color: KostaraColors.onSurfaceMuted,
            ),
          ),
        ],
      ),
    );
  }
}

