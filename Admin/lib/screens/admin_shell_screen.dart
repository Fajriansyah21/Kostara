import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/kostara_bento_card.dart';
import '../widgets/kostara_floating_navbar.dart';
import '../widgets/kostara_header.dart';
import '../widgets/kostara_pill_button.dart';
import 'dashboard_admin_screen.dart';

class AdminShellScreen extends StatefulWidget {
  const AdminShellScreen({super.key});

  @override
  State<AdminShellScreen> createState() => _AdminShellScreenState();
}

class _AdminShellScreenState extends State<AdminShellScreen> {
  static const double _navbarBottomSpace = 108;

  int _currentIndex = 0;
  int _keuanganSectionIndex = 0; // 0: Tagihan & WA, 1: Arus Kas

  void _handleNavTap(int index) {
    if (index == 4) {
      _showLainnyaSheet();
      return;
    }
    setState(() {
      _currentIndex = index;
    });
  }

  void _openKeuangan(int sectionIndex) {
    setState(() {
      _keuanganSectionIndex = sectionIndex;
      _currentIndex = 3;
    });
  }

  void _openModulePreview(String title, String frCode) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$title ($frCode) akan ditambahkan pada step berikutnya.',
        ),
      ),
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

  void _showLainnyaSheet() {
    final dash = context.read<DashboardProvider>().dashboard;
    final komplainAktif = dash?.komplainAktif ?? 0;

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
                          subtitle: 'FR-08',
                          icon: Icons.report_problem_outlined,
                          tone: BentoTone.dusty,
                          badgeCount: komplainAktif,
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            _openModulePreview('Manajemen Komplain', 'FR-08');
                          },
                        ),
                      ),
                      const SizedBox(width: KostaraSpacing.md),
                      Expanded(
                        child: _SheetBentoTile(
                          title: 'Pengumuman',
                          subtitle: 'FR-09',
                          icon: Icons.campaign_outlined,
                          tone: BentoTone.warm,
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            _openModulePreview('Papan Pengumuman', 'FR-09');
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
    final dash = context.watch<DashboardProvider>().dashboard;
    final penghuniBadge = dash?.pembayaranMenungguKonfirmasi ?? 0;
    final lainnyaBadge = dash?.komplainAktif ?? 0;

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
                    _openModulePreview('Manajemen Komplain', 'FR-08'),
                onOpenPengumuman: () =>
                    _openModulePreview('Papan Pengumuman', 'FR-09'),
              ),
              const _ModulePlaceholderView(
                eyebrow: 'FR-11',
                firstTitle: 'KELOLA',
                secondTitle: 'UNIT.',
                icon: Icons.home_work_outlined,
                emptyTitle: 'Manajemen Unit & Kamar',
                emptyMessage: 'Daftar unit, filter status, galeri foto kamar, dan tombol tambah unit akan dipasang di step berikutnya.',
              ),
              const _ModulePlaceholderView(
                eyebrow: 'FR-06 • FR-07 • FR-12',
                firstTitle: 'DATA',
                secondTitle: 'PENGHUNI.',
                icon: Icons.people_outline_rounded,
                emptyTitle: 'Verifikasi, Pembayaran & PDF Pak RT',
                emptyMessage: 'Pemeriksaan KTP/KK/wajah, konfirmasi bayar, unggah perjanjian, dan kirim PDF ke Pak RT akan dipasang di sini.',
              ),
              _KeuanganPlaceholderTab(
                sectionIndex: _keuanganSectionIndex,
                onSectionChanged: (index) {
                  setState(() {
                    _keuanganSectionIndex = index;
                  });
                },
              ),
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

class _KeuanganPlaceholderTab extends StatelessWidget {
  final int sectionIndex;
  final ValueChanged<int> onSectionChanged;

  const _KeuanganPlaceholderTab({
    required this.sectionIndex,
    required this.onSectionChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isTagihan = sectionIndex == 0;

    return _ModulePlaceholderView(
      eyebrow: isTagihan ? 'FR-13' : 'FR-14',
      firstTitle: 'PUSAT',
      secondTitle: 'KEUANGAN.',
      icon: isTagihan
          ? Icons.receipt_long_outlined
          : Icons.account_balance_wallet_outlined,
      emptyTitle: isTagihan ? 'Tagihan Sampah & Pengingat WA' : 'Arus Kas',
      emptyMessage: isTagihan
          ? 'Generator tagihan sampah bulanan dan tombol kirim pengingat jatuh tempo WhatsApp akan dipasang di sini.'
          : 'Rekap pemasukan, input biaya perawatan, dan hitungan keuntungan bersih akan dipasang di sini.',
      headerExtra: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: KostaraColors.surfaceMuted,
          borderRadius: BorderRadius.circular(KostaraRadius.full),
        ),
        child: Row(
          children: [
            Expanded(
              child: _SegmentPill(
                label: 'Tagihan & WA',
                selected: isTagihan,
                onTap: () => onSectionChanged(0),
              ),
            ),
            Expanded(
              child: _SegmentPill(
                label: 'Arus Kas',
                selected: !isTagihan,
                onTap: () => onSectionChanged(1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentPill({
    required this.label,
    required this.selected,
    required this.onTap,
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
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          decoration: BoxDecoration(
            color: selected ? KostaraColors.deepOcean : Colors.transparent,
            borderRadius: BorderRadius.circular(KostaraRadius.full),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: selected
                  ? KostaraColors.warmIvory
                  : KostaraColors.onSurfaceDeep,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _ModulePlaceholderView extends StatelessWidget {
  final String eyebrow;
  final String firstTitle;
  final String secondTitle;
  final IconData icon;
  final String emptyTitle;
  final String emptyMessage;
  final Widget? headerExtra;

  const _ModulePlaceholderView({
    required this.eyebrow,
    required this.firstTitle,
    required this.secondTitle,
    required this.icon,
    required this.emptyTitle,
    required this.emptyMessage,
    this.headerExtra,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: KostaraHeaderBackdrop(
        washHeight: 280,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              KostaraSpacing.page,
              KostaraSpacing.lg,
              KostaraSpacing.page,
              108,
            ),
            children: [
              KostaraTwoToneTitle(
                eyebrow: eyebrow,
                firstText: firstTitle,
                secondText: secondTitle,
                fontSize: 30,
              ),
              if (headerExtra != null) ...[
                const SizedBox(height: KostaraSpacing.lg),
                headerExtra!,
              ],
              const SizedBox(height: KostaraSpacing.lg),
              KostaraStateView.empty(
                icon: icon,
                title: emptyTitle,
                message: emptyMessage,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
