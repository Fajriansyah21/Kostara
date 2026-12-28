import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/format_helper.dart';
import '../models/dashboard_model.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/kostara_arc_decorator.dart';
import '../widgets/kostara_bento_card.dart';
import '../widgets/kostara_header.dart';
import '../widgets/kostara_pill_button.dart';
import '../widgets/metric_summary_card.dart';

class DashboardAdminScreen extends StatefulWidget {
  final double bottomInset;
  final ValueChanged<int>? onNavigateTab;
  final ValueChanged<int>? onOpenKeuangan;
  final VoidCallback? onOpenKomplain;
  final VoidCallback? onOpenPengumuman;

  const DashboardAdminScreen({
    super.key,
    this.bottomInset = KostaraSpacing.section,
    this.onNavigateTab,
    this.onOpenKeuangan,
    this.onOpenKomplain,
    this.onOpenPengumuman,
  });

  @override
  State<DashboardAdminScreen> createState() => _DashboardAdminScreenState();
}

class _DashboardAdminScreenState extends State<DashboardAdminScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<DashboardProvider>().fetchDashboard();
      }
    });
  }

  void _showComingSoon(String namaMenu) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$namaMenu akan ditambahkan pada step berikutnya.'),
      ),
    );
  }

  void _openTab(int index, String fallbackLabel) {
    if (widget.onNavigateTab != null) {
      widget.onNavigateTab!(index);
    } else {
      _showComingSoon(fallbackLabel);
    }
  }

  void _openKeuangan(int sectionIndex, String fallbackLabel) {
    if (widget.onOpenKeuangan != null) {
      widget.onOpenKeuangan!(sectionIndex);
    } else {
      _showComingSoon(fallbackLabel);
    }
  }

  void _openKomplain() {
    if (widget.onOpenKomplain != null) {
      widget.onOpenKomplain!();
    } else {
      _showComingSoon('Komplain');
    }
  }

  void _openPengumuman() {
    if (widget.onOpenPengumuman != null) {
      widget.onOpenPengumuman!();
    } else {
      _showComingSoon('Pengumuman');
    }
  }

  Future<void> _logout() async {
    final dash = context.read<DashboardProvider>();
    final auth = context.read<AuthProvider>();
    dash.clear();
    await auth.logout();
  }

  String _formatPeriode(String periode) {
    final parts = periode.split('-');
    if (parts.length != 2) {
      return periode;
    }
    final year = parts[0];
    final month = int.tryParse(parts[1]);
    const namaBulan = <String>[
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    if (month == null || month < 1 || month > 12) {
      return periode;
    }
    return '${namaBulan[month - 1]} $year';
  }

  String _formatRupiahRingkas(double value) {
    final isNegative = value < 0;
    final absVal = value.abs();
    final prefix = isNegative ? '-Rp ' : 'Rp ';

    String trimDecimal(double n) {
      final text = n.toStringAsFixed(1);
      final cleaned = text.endsWith('.0')
          ? text.substring(0, text.length - 2)
          : text;
      return cleaned.replaceAll('.', ',');
    }

    if (absVal >= 1000000000) {
      return '$prefix${trimDecimal(absVal / 1000000000)}M';
    }
    if (absVal >= 1000000) {
      return '$prefix${trimDecimal(absVal / 1000000)}jt';
    }
    if (absVal >= 1000) {
      return '$prefix${(absVal / 1000).round()}rb';
    }
    return '${isNegative ? '-' : ''}${FormatHelper.rupiah(absVal)}';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final dash = context.watch<DashboardProvider>();
    final data = dash.dashboard;

    final rawName = auth.user?.namaLengkap.trim() ?? '';
    final namaAdmin = rawName.isEmpty ? 'Pemilik' : rawName;
    final periodeLabel = _formatPeriode(data?.periode ?? dash.periode);

    return Scaffold(
      body: KostaraHeaderBackdrop(
        washHeight: 300,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  KostaraSpacing.page,
                  KostaraSpacing.lg,
                  KostaraSpacing.page,
                  KostaraSpacing.sm,
                ),
                child: _buildTopHeader(
                  context,
                  namaAdmin: namaAdmin,
                  periodeLabel: periodeLabel,
                  isLoading: dash.isLoading,
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: KostaraColors.deepOcean,
                  backgroundColor: KostaraColors.surfaceCard,
                  onRefresh: () => dash.fetchDashboard(),
                  child: _buildBody(context, dash, data),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader(
    BuildContext context, {
    required String namaAdmin,
    required String periodeLabel,
    required bool isLoading,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo, $namaAdmin',
                style: textTheme.titleLarge?.copyWith(
                  color: KostaraColors.onSurfaceDeep,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Text(
                    periodeLabel,
                    style: KostaraTextStyles.mono(
                      fontSize: 12,
                      color: KostaraColors.onSurfaceMuted,
                    ),
                  ),
                  const SizedBox(width: KostaraSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: KostaraColors.deepOcean.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(KostaraRadius.full),
                    ),
                    child: Text(
                      'FR-10',
                      style: KostaraTextStyles.mono(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: KostaraColors.deepOcean,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: KostaraSpacing.sm),
        KostaraCircleIconButton(
          icon: Icons.refresh_rounded,
          tooltip: 'Muat ulang',
          onPressed: isLoading
              ? null
              : () => context.read<DashboardProvider>().fetchDashboard(),
        ),
        const SizedBox(width: KostaraSpacing.sm),
        KostaraCircleIconButton(
          icon: Icons.logout_rounded,
          tooltip: 'Keluar',
          onPressed: _logout,
        ),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context,
    DashboardProvider dash,
    DashboardModel? data,
  ) {
    if (dash.isLoading && data == null) {
      return const Center(
        child: CircularProgressIndicator(color: KostaraColors.deepOcean),
      );
    }

    if (data == null && dash.errorMessage != null) {
      return LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: KostaraStateView.error(
                message: dash.errorMessage,
                onAction: () => dash.fetchDashboard(),
              ),
            ),
          );
        },
      );
    }

    final d =
        data ??
        DashboardModel(
          periode: dash.periode,
          totalUnit: 0,
          terisi: 0,
          kosong: 0,
          menunggak: 0,
          pemasukanBulanIni: 0,
          pengeluaranBulanIni: 0,
          keuntunganBersih: 0,
          komplainAktif: 0,
          pembayaranMenungguKonfirmasi: 0,
        );

    final labaPositif = d.keuntunganBersih >= 0;
    final okupansiPersen = d.totalUnit <= 0
        ? 0
        : ((d.terisi / d.totalUnit) * 100).round();
    final totalTugas = d.pembayaranMenungguKonfirmasi + d.komplainAktif;
    final double totalArus = d.pemasukanBulanIni + d.pengeluaranBulanIni;
    final double rasioMasuk = totalArus <= 0
        ? 0.5
        : (d.pemasukanBulanIni / totalArus).clamp(0.0, 1.0).toDouble();
    final int flexMasuk = (rasioMasuk * 100).round();
    final int flexKeluar = 100 - flexMasuk;

    final textTheme = Theme.of(context).textTheme;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        KostaraSpacing.page,
        KostaraSpacing.sm,
        KostaraSpacing.page,
        widget.bottomInset,
      ),
      children: [
        if (dash.errorMessage != null) ...[
          _buildErrorBanner(context, dash.errorMessage!),
          const SizedBox(height: KostaraSpacing.md),
        ],

        // Hero stat dengan arc line & pill callout
        _buildHeroStat(
          context,
          totalUnit: d.totalUnit,
          okupansiPersen: okupansiPersen,
        ),
        const SizedBox(height: KostaraSpacing.lg),

        // Grid Bento 2x2 metrik utama
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: MetricSummaryCard(
                  label: 'Terisi',
                  value: '${d.terisi}',
                  icon: Icons.door_front_door_rounded,
                  tone: BentoTone.deep,
                  onTap: () => _openTab(1, 'Unit & Kamar'),
                ),
              ),
              const SizedBox(width: KostaraSpacing.md),
              Expanded(
                child: MetricSummaryCard(
                  label: 'Kosong',
                  value: '${d.kosong}',
                  icon: Icons.meeting_room_outlined,
                  tone: BentoTone.dusty,
                  onTap: () => _openTab(1, 'Unit & Kamar'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: KostaraSpacing.md),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: MetricSummaryCard(
                  label: 'Menunggak',
                  value: '${d.menunggak}',
                  icon: Icons.warning_amber_rounded,
                  color: KostaraColors.warning,
                  tone: BentoTone.warm,
                  onTap: () => _openKeuangan(0, 'Tagihan & WA'),
                ),
              ),
              const SizedBox(width: KostaraSpacing.md),
              Expanded(
                child: _buildProfitBentoCard(
                  context,
                  laba: d.keuntunganBersih,
                  labaPositif: labaPositif,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: KostaraSpacing.lg),

        // Ringkasan Keuangan Bulan Ini
        BentoCard(
          tone: BentoTone.light,
          onTap: () => _openKeuangan(1, 'Arus Kas'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Keuangan Bulan Ini',
                      style: textTheme.titleSmall,
                    ),
                  ),
                  const KostaraArrowCircle(
                    size: 28,
                    backgroundColor: KostaraColors.surfaceMuted,
                    iconColor: KostaraColors.deepOcean,
                  ),
                ],
              ),
              if (totalArus > 0) ...[
                const SizedBox(height: KostaraSpacing.md),
                ClipRRect(
                  borderRadius: BorderRadius.circular(KostaraRadius.full),
                  child: SizedBox(
                    height: 8,
                    child: Row(
                      children: [
                        if (flexMasuk > 0)
                          Expanded(
                            flex: flexMasuk,
                            child: Container(color: KostaraColors.deepOcean),
                          ),
                        if (flexKeluar > 0)
                          Expanded(
                            flex: flexKeluar,
                            child: Container(color: KostaraColors.sandyBeige),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: KostaraSpacing.lg),
              _financeRow(
                context,
                label: 'Pemasukan',
                value: FormatHelper.rupiah(d.pemasukanBulanIni),
                valueColor: KostaraColors.success,
                dotColor: KostaraColors.deepOcean,
              ),
              const SizedBox(height: KostaraSpacing.sm),
              _financeRow(
                context,
                label: 'Pengeluaran',
                value: FormatHelper.rupiah(d.pengeluaranBulanIni),
                valueColor: KostaraColors.error,
                dotColor: KostaraColors.sandyBeige,
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: KostaraSpacing.md),
                child: Divider(),
              ),
              _financeRow(
                context,
                label: 'Keuntungan Bersih',
                value: FormatHelper.rupiah(d.keuntunganBersih),
                valueColor: labaPositif
                    ? KostaraColors.deepOcean
                    : KostaraColors.error,
                bold: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: KostaraSpacing.lg),

        // Perlu Tindakan
        BentoCard(
          tone: BentoTone.light,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Perlu Tindakan', style: textTheme.titleSmall),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: totalTugas > 0
                          ? KostaraColors.sandyBeige.withValues(alpha: 0.65)
                          : KostaraColors.success.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(KostaraRadius.full),
                    ),
                    child: Text(
                      totalTugas > 0 ? '$totalTugas Tugas' : 'Aman',
                      style: KostaraTextStyles.mono(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: totalTugas > 0
                            ? KostaraColors.onSurfaceDeep
                            : KostaraColors.success,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: KostaraSpacing.md),
              _actionRow(
                context,
                icon: Icons.payments_outlined,
                label: 'Pembayaran menunggu konfirmasi',
                count: d.pembayaranMenungguKonfirmasi,
                accent: KostaraColors.warning,
                onTap: () => _openTab(2, 'Penghuni'),
              ),
              const SizedBox(height: KostaraSpacing.sm),
              _actionRow(
                context,
                icon: Icons.build_outlined,
                label: 'Komplain aktif',
                count: d.komplainAktif,
                accent: KostaraColors.error,
                onTap: _openKomplain,
              ),
            ],
          ),
        ),
        const SizedBox(height: KostaraSpacing.xl),

        // Grid Menu Pengelolaan 2x3
        Text(
          'MENU PENGELOLAAN',
          style: KostaraTextStyles.mono(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: KostaraColors.onSurfaceMuted,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: KostaraSpacing.md),
        _menuRow(
          context,
          _MenuTileData(
            label: 'Unit & Kamar',
            icon: Icons.home_work_outlined,
            tone: BentoTone.light,
            onTap: () => _openTab(1, 'Unit & Kamar'),
          ),
          _MenuTileData(
            label: 'Penghuni',
            icon: Icons.people_outline_rounded,
            tone: BentoTone.warm,
            badgeCount: d.pembayaranMenungguKonfirmasi,
            onTap: () => _openTab(2, 'Penghuni'),
          ),
        ),
        const SizedBox(height: KostaraSpacing.md),
        _menuRow(
          context,
          _MenuTileData(
            label: 'Tagihan & WA',
            icon: Icons.receipt_long_outlined,
            tone: BentoTone.dusty,
            onTap: () => _openKeuangan(0, 'Tagihan & WA'),
          ),
          _MenuTileData(
            label: 'Arus Kas',
            icon: Icons.account_balance_wallet_outlined,
            tone: BentoTone.light,
            onTap: () => _openKeuangan(1, 'Arus Kas'),
          ),
        ),
        const SizedBox(height: KostaraSpacing.md),
        _menuRow(
          context,
          _MenuTileData(
            label: 'Komplain',
            icon: Icons.report_problem_outlined,
            tone: BentoTone.dusty,
            badgeCount: d.komplainAktif,
            onTap: _openKomplain,
          ),
          _MenuTileData(
            label: 'Pengumuman',
            icon: Icons.campaign_outlined,
            tone: BentoTone.warm,
            onTap: _openPengumuman,
          ),
        ),
      ],
    );
  }

  Widget _buildErrorBanner(BuildContext context, String message) {
    return Container(
      padding: const EdgeInsets.all(KostaraSpacing.md),
      decoration: BoxDecoration(
        color: KostaraColors.error.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(KostaraRadius.base),
        border: Border.all(color: KostaraColors.error.withValues(alpha: 0.30)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: KostaraColors.error,
          ),
          const SizedBox(width: KostaraSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: KostaraColors.error),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroStat(
    BuildContext context, {
    required int totalUnit,
    required int okupansiPersen,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return SizedBox(
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned.fill(
            child: Align(
              alignment: Alignment.center,
              child: KostaraArcDecoration(
                height: 118,
                color: KostaraColors.softTaupe,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: KostaraSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$totalUnit',
                        style: textTheme.displaySmall?.copyWith(
                          fontSize: 64,
                          height: 1.0,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -2.0,
                          color: KostaraColors.deepOcean,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Total Unit',
                        style: textTheme.titleSmall?.copyWith(
                          color: KostaraColors.onSurfaceMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildHeroPill(
                      label: 'Terpantau',
                      icon: Icons.verified_outlined,
                      backgroundColor: KostaraColors.sandyBeige.withValues(
                        alpha: 0.72,
                      ),
                      foregroundColor: KostaraColors.onSurfaceDeep,
                    ),
                    const SizedBox(height: KostaraSpacing.sm),
                    _buildHeroPill(
                      label: '$okupansiPersen% Terisi',
                      icon: Icons.pie_chart_outline_rounded,
                      backgroundColor: KostaraColors.surfaceCard,
                      foregroundColor: KostaraColors.deepOcean,
                      borderColor: KostaraColors.softTaupe.withValues(
                        alpha: 0.55,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroPill({
    required String label,
    required IconData icon,
    required Color backgroundColor,
    required Color foregroundColor,
    Color? borderColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(KostaraRadius.full),
        border: borderColor == null ? null : Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foregroundColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: KostaraTextStyles.mono(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: foregroundColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfitBentoCard(
    BuildContext context, {
    required double laba,
    required bool labaPositif,
  }) {
    final accent = labaPositif ? KostaraColors.deepOcean : KostaraColors.error;

    return BentoCard(
      tone: BentoTone.light,
      onTap: () => _openKeuangan(1, 'Arus Kas'),
      padding: const EdgeInsets.all(KostaraSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(KostaraRadius.sm + 4),
                ),
                child: Icon(
                  labaPositif
                      ? Icons.trending_up_rounded
                      : Icons.trending_down_rounded,
                  color: accent,
                  size: 18,
                ),
              ),
              const Spacer(),
              KostaraArrowCircle(
                size: 28,
                backgroundColor: KostaraColors.surfaceMuted.withValues(
                  alpha: 0.6,
                ),
                iconColor: KostaraColors.deepOcean,
              ),
            ],
          ),
          const SizedBox(height: KostaraSpacing.md),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _formatRupiahRingkas(laba),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: KostaraColors.onSurfaceDeep,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Keuntungan Bersih',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: KostaraColors.onSurfaceMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _financeRow(
    BuildContext context, {
    required String label,
    required String value,
    required Color valueColor,
    Color? dotColor,
    bool bold = false,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        if (dotColor != null) ...[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: KostaraSpacing.sm),
        ],
        Expanded(
          child: Text(
            label,
            style: (bold ? textTheme.labelLarge : textTheme.bodyMedium)
                ?.copyWith(
                  color: bold
                      ? KostaraColors.onSurfaceDeep
                      : KostaraColors.onSurfaceMuted,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: KostaraSpacing.md),
        Text(
          value,
          style: (bold ? textTheme.labelLarge : textTheme.bodyMedium)?.copyWith(
            color: valueColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _actionRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required int count,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Material(
      color: KostaraColors.warmIvory.withValues(alpha: 0.72),
      borderRadius: BorderRadius.circular(KostaraRadius.base),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: KostaraSpacing.md,
            vertical: KostaraSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(KostaraRadius.sm + 4),
                ),
                child: Icon(icon, size: 18, color: accent),
              ),
              const SizedBox(width: KostaraSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: KostaraColors.onSurfaceDeep,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: KostaraSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(KostaraRadius.full),
                ),
                child: Text(
                  '$count',
                  style: KostaraTextStyles.mono(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuRow(
    BuildContext context,
    _MenuTileData left,
    _MenuTileData right,
  ) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _menuTile(context, left)),
          const SizedBox(width: KostaraSpacing.md),
          Expanded(child: _menuTile(context, right)),
        ],
      ),
    );
  }

  Widget _menuTile(BuildContext context, _MenuTileData item) {
    return BentoCard(
      tone: item.tone,
      radius: KostaraRadius.md,
      padding: const EdgeInsets.all(KostaraSpacing.lg),
      onTap: item.onTap ?? () => _showComingSoon(item.label),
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
                child: Icon(
                  item.icon,
                  color: KostaraColors.deepOcean,
                  size: 20,
                ),
              ),
              const Spacer(),
              if (item.badgeCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: KostaraColors.deepOcean,
                    borderRadius: BorderRadius.circular(KostaraRadius.full),
                  ),
                  child: Text(
                    '${item.badgeCount}',
                    style: KostaraTextStyles.mono(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: KostaraColors.warmIvory,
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
            item.label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: KostaraColors.onSurfaceDeep,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _MenuTileData {
  final String label;
  final IconData icon;
  final BentoTone tone;
  final int badgeCount;
  final VoidCallback? onTap;

  const _MenuTileData({
    required this.label,
    required this.icon,
    required this.tone,
    this.badgeCount = 0,
    this.onTap,
  });
}
