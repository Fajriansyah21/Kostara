import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/format_helper.dart';
import '../../models/kontrak_model.dart';
import '../../models/verifikasi_model.dart';
import 'detail_penghuni_screen.dart';
import '../../providers/penghuni_provider.dart';
import '../../widgets/kostara_bento_card.dart';
import '../../widgets/kostara_header.dart';
import '../../widgets/kostara_pill_button.dart';
import '../../widgets/private_image.dart';
import '../../widgets/status_badge.dart';

class DaftarPenghuniScreen extends StatefulWidget {
  final double bottomInset;
  final ValueChanged<KontrakModel>? onOpenKontrak;

  const DaftarPenghuniScreen({
    super.key,
    this.bottomInset = 108,
    this.onOpenKontrak,
  });

  @override
  State<DaftarPenghuniScreen> createState() => _DaftarPenghuniScreenState();
}

class _DaftarPenghuniScreenState extends State<DaftarPenghuniScreen> {
  int _selectedTab = 0;
  String _verifikasiFilter = 'Semua';
  String _kontrakFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PenghuniProvider>().fetchAll();
    });
  }

  Future<void> _refresh() => context.read<PenghuniProvider>().fetchAll();

  List<VerifikasiModel> _filterVerifikasi(List<VerifikasiModel> items) {
    final status = switch (_verifikasiFilter) {
      'Menunggu' => 'menunggu',
      'Disetujui' => 'disetujui',
      'Ditolak' => 'ditolak',
      _ => null,
    };
    if (status == null) return items;
    return items.where((item) => item.statusVerifikasi == status).toList();
  }

  List<KontrakModel> _filterKontrak(List<KontrakModel> items) {
    final status = switch (_kontrakFilter) {
      'Menunggu Bayar' => 'menunggu_bayar',
      'Aktif' => 'aktif',
      'Menunggak' => 'menunggak',
      'Selesai' => 'selesai',
      _ => null,
    };
    if (status == null) return items;
    return items.where((item) => item.statusKontrak == status).toList();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _approveVerifikasi(
    VerifikasiModel item,
    BuildContext sheetContext,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Setujui verifikasi?'),
        content: const Text('Data identitas penyewa akan ditandai disetujui.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Setujui'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || !sheetContext.mounted) return;

    final error = await context.read<PenghuniProvider>().updateStatusVerifikasi(
      item.id,
      status: 'disetujui',
    );
    if (!mounted || !sheetContext.mounted) return;
    if (error == null) {
      Navigator.of(sheetContext).pop();
      _showMessage('Verifikasi disetujui.');
    } else {
      _showMessage('Gagal menyetujui verifikasi: $error');
    }
  }

  Future<void> _rejectVerifikasi(
    VerifikasiModel item,
    BuildContext sheetContext,
  ) async {
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tolak verifikasi'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Catatan revisi',
              hintText: 'Jelaskan data yang perlu diperbaiki',
              border: OutlineInputBorder(),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Catatan revisi wajib diisi.'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(dialogContext).pop(true);
              }
            },
            child: const Text('Tolak'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted || !sheetContext.mounted) {
      controller.dispose();
      return;
    }

    final catatan = controller.text.trim();
    controller.dispose();
    final error = await context.read<PenghuniProvider>().updateStatusVerifikasi(
      item.id,
      status: 'ditolak',
      catatanRevisi: catatan,
    );
    if (!mounted || !sheetContext.mounted) return;
    if (error == null) {
      Navigator.of(sheetContext).pop();
      _showMessage('Verifikasi ditolak.');
    } else {
      _showMessage('Gagal menolak verifikasi: $error');
    }
  }

  Future<void> _showVerifikasiSheet(VerifikasiModel item) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: KostaraColors.warmIvory,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(KostaraRadius.xl),
        ),
      ),
      builder: (sheetContext) {
        final user = item.user;
        final canReview = item.statusVerifikasi == 'menunggu' ||
            item.statusVerifikasi == 'ditolak';
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              KostaraSpacing.page,
              KostaraSpacing.lg,
              KostaraSpacing.page,
              MediaQuery.viewInsetsOf(sheetContext).bottom + KostaraSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Detail Verifikasi',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: KostaraSpacing.md),
                _detailRow('Nama penyewa', user?.namaLengkap ?? '-'),
                _detailRow('Email', user?.email ?? '-'),
                _detailRow('No. HP', user?.noHp ?? '-'),
                _detailRow('NIK', item.nik),
                _detailRow('Pekerjaan', item.pekerjaan),
                _detailRow('No. WA darurat', item.noWaDarurat),
                _detailRow('Status', item.statusVerifikasi),
                if (item.catatanRevisi?.trim().isNotEmpty ?? false)
                  _detailRow('Catatan revisi', item.catatanRevisi!),
                const SizedBox(height: KostaraSpacing.md),
                _privatePhoto('Foto KTP', item.fotoKtpUrl),
                const SizedBox(height: KostaraSpacing.md),
                _privatePhoto('Foto KK', item.fotoKkUrl),
                const SizedBox(height: KostaraSpacing.md),
                _privatePhoto('Foto Wajah', item.fotoWajahUrl),
                if (canReview) ...[
                  const SizedBox(height: KostaraSpacing.lg),
                  KostaraPillButton(
                    label: 'Setujui',
                    icon: Icons.check_rounded,
                    onPressed: () => _approveVerifikasi(item, sheetContext),
                  ),
                  const SizedBox(height: KostaraSpacing.sm),
                  KostaraPillButton(
                    label: 'Tolak',
                    icon: Icons.close_rounded,
                    outlined: true,
                    onPressed: () => _rejectVerifikasi(item, sheetContext),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: KostaraSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: KostaraSpacing.xs),
          SelectableText(value.isEmpty ? '-' : value),
        ],
      ),
    );
  }

  Widget _privatePhoto(String label, String? url) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: KostaraSpacing.xs),
        PrivateImage(
          url: url,
          width: double.infinity,
          height: 190,
          label: label,
        ),
      ],
    );
  }

  Widget _tabButton({
    required String label,
    required int count,
    required int index,
  }) {
    final selected = _selectedTab == index;
    return Expanded(
      child: Material(
        color: selected ? KostaraColors.deepOcean : Colors.transparent,
        borderRadius: BorderRadius.circular(KostaraRadius.full),
        child: InkWell(
          borderRadius: BorderRadius.circular(KostaraRadius.full),
          onTap: () => setState(() => _selectedTab = index),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected
                          ? KostaraColors.warmIvory
                          : KostaraColors.onSurfaceDeep,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (count > 0) ...[
                  const SizedBox(width: KostaraSpacing.xs),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: selected
                          ? KostaraColors.warmIvory
                          : KostaraColors.error,
                      borderRadius: BorderRadius.circular(KostaraRadius.full),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        color: selected
                            ? KostaraColors.deepOcean
                            : KostaraColors.onError,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabs(PenghuniProvider provider) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: KostaraColors.surfaceMuted,
        borderRadius: BorderRadius.circular(KostaraRadius.full),
      ),
      child: Row(
        children: [
          _tabButton(
            label: 'Verifikasi',
            count: provider.pendingVerifikasiCount,
            index: 0,
          ),
          _tabButton(
            label: 'Kontrak',
            count: provider.pendingPembayaranCount,
            index: 1,
          ),
        ],
      ),
    );
  }

  Widget _filters({required bool verification}) {
    final options = verification
        ? const ['Semua', 'Menunggu', 'Disetujui', 'Ditolak']
        : const ['Semua', 'Menunggu Bayar', 'Aktif', 'Menunggak', 'Selesai'];
    final selected = verification ? _verifikasiFilter : _kontrakFilter;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final option in options)
            Padding(
              padding: const EdgeInsets.only(right: KostaraSpacing.sm),
              child: ChoiceChip(
                label: Text(option),
                selected: option == selected,
                onSelected: (_) => setState(() {
                  if (verification) {
                    _verifikasiFilter = option;
                  } else {
                    _kontrakFilter = option;
                  }
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _verifikasiCard(VerifikasiModel item) {
    final user = item.user;
    final contact = [
      if (user?.email?.isNotEmpty ?? false) user!.email!,
      if (user?.noHp?.isNotEmpty ?? false) user!.noHp!,
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: KostaraSpacing.md),
      child: BentoCard(
        tone: BentoTone.light,
        onTap: () => _showVerifikasiSheet(item),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    user?.namaLengkap ?? 'Penyewa',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                StatusBadge(status: item.statusVerifikasi),
              ],
            ),
            if (contact.isNotEmpty) ...[
              const SizedBox(height: KostaraSpacing.xs),
              Text(contact, style: KostaraTextStyles.mono(fontSize: 10)),
            ],
            const SizedBox(height: KostaraSpacing.md),
            _detailRow('NIK', item.nik),
            _detailRow('Pekerjaan', item.pekerjaan),
            _detailRow('No. WA darurat', item.noWaDarurat),
            if (item.catatanRevisi?.trim().isNotEmpty ?? false)
              _detailRow('Catatan revisi', item.catatanRevisi!),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _showVerifikasiSheet(item),
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('Tinjau'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _pendingPayments(PenghuniProvider provider, int kontrakId) {
    return provider
        .tagihanByKontrak(kontrakId)
        .expand((tagihan) => tagihan.pembayaran)
        .where((pembayaran) => pembayaran.statusKonfirmasi == 'menunggu')
        .length;
  }

  Widget _documentChip(String label, bool exists) {
    final color = exists ? KostaraColors.success : KostaraColors.onSurfaceMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: exists
            ? KostaraColors.success.withValues(alpha: 0.12)
            : KostaraColors.surfaceMuted,
        borderRadius: BorderRadius.circular(KostaraRadius.full),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        '$label ${exists ? 'sudah ada' : 'belum ada'}',
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _kontrakCard(KontrakModel item, PenghuniProvider provider) {
    final unit = item.unit;
    final pembayaranMenunggu = _pendingPayments(provider, item.id);
    final perjanjianAda = item.perjanjianUrl?.trim().isNotEmpty ?? false;
    final pdfRtAda = item.pdfRtUrl?.trim().isNotEmpty ?? false;
    return Padding(
      padding: const EdgeInsets.only(bottom: KostaraSpacing.md),
      child: BentoCard(
        tone: BentoTone.light,
        onTap: () {
          final callback = widget.onOpenKontrak;
          if (callback != null) {
            callback(item);
          } else {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => DetailPenghuniScreen(kontrakId: item.id),
              ),
            );
          }
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${unit?.kodeUnit ?? '-'} · ${unit?.namaUnit ?? 'Unit'}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: KostaraSpacing.xs),
                      Text(item.user?.namaLengkap ?? 'Penyewa'),
                    ],
                  ),
                ),
                StatusBadge(status: item.statusKontrak),
              ],
            ),
            const SizedBox(height: KostaraSpacing.md),
            Text('${item.tanggalMulai} sampai ${item.tanggalSelesai}'),
            const SizedBox(height: KostaraSpacing.xs),
            Text('Harga kesepakatan: ${FormatHelper.rupiah(item.hargaKesepakatan)}'),
            Text('Skema bayar: ${item.skemaBayar}'),
            if (pembayaranMenunggu > 0) ...[
              const SizedBox(height: KostaraSpacing.sm),
              StatusBadge(
                status: 'menunggu',
                label: '$pembayaranMenunggu pembayaran menunggu',
              ),
            ],
            const SizedBox(height: KostaraSpacing.md),
            Wrap(
              spacing: KostaraSpacing.sm,
              runSpacing: KostaraSpacing.sm,
              children: [
                _documentChip('Perjanjian', perjanjianAda),
                _documentChip('PDF RT', pdfRtAda),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(PenghuniProvider provider) {
    final error = provider.errorMessage;
    if (error != null && !provider.isLoading) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(bottom: widget.bottomInset),
        children: [
          SizedBox(
            height: 300,
            child: KostaraStateView.error(
              message: 'Data belum bisa dimuat. $error',
              onAction: _refresh,
            ),
          ),
        ],
      );
    }

    if (provider.isLoading &&
        provider.verifikasiList.isEmpty &&
        provider.kontrakList.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(bottom: widget.bottomInset),
        children: const [
          SizedBox(
            height: 300,
            child: Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ],
      );
    }

    if (_selectedTab == 0) {
      final items = _filterVerifikasi(provider.verifikasiList);
      if (items.isEmpty) {
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(bottom: widget.bottomInset),
          children: [
            SizedBox(
              height: 300,
              child: KostaraStateView.empty(
                title: 'Belum ada data verifikasi',
                message: _verifikasiFilter == 'Semua'
                    ? 'Data verifikasi penyewa akan muncul di sini.'
                    : 'Tidak ada data untuk filter $_verifikasiFilter.',
              ),
            ),
          ],
        );
      }
      return ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          KostaraSpacing.page,
          KostaraSpacing.md,
          KostaraSpacing.page,
          widget.bottomInset,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) => _verifikasiCard(items[index]),
      );
    }

    final items = _filterKontrak(provider.kontrakList);
    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(bottom: widget.bottomInset),
        children: [
          SizedBox(
            height: 300,
            child: KostaraStateView.empty(
              title: 'Belum ada data kontrak',
              message: _kontrakFilter == 'Semua'
                  ? 'Data kontrak penyewa akan muncul di sini.'
                  : 'Tidak ada kontrak untuk filter $_kontrakFilter.',
            ),
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        KostaraSpacing.page,
        KostaraSpacing.md,
        KostaraSpacing.page,
        widget.bottomInset,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) => _kontrakCard(items[index], provider),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PenghuniProvider>();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                KostaraSpacing.page,
                KostaraSpacing.lg,
                KostaraSpacing.page,
                KostaraSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const KostaraTwoToneTitle(
                    firstText: 'Penghuni',
                    secondText: '',
                    fontSize: 30,
                  ),
                  const SizedBox(height: KostaraSpacing.xs),
                  Text(
                    'Verifikasi identitas & daftar kontrak',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: KostaraColors.onSurfaceMuted,
                    ),
                  ),
                  const SizedBox(height: KostaraSpacing.lg),
                  _tabs(provider),
                  const SizedBox(height: KostaraSpacing.md),
                  _filters(verification: _selectedTab == 0),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: _content(provider),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
