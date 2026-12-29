import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/format_helper.dart';
import '../../core/pdf_share_helper.dart';
import '../../models/kontrak_model.dart';
import '../../models/pembayaran_model.dart';
import '../../models/tagihan_model.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/penghuni_provider.dart';
import '../../providers/unit_provider.dart';
import '../../widgets/kostara_bento_card.dart';
import '../../widgets/kostara_pill_button.dart';
import '../../widgets/private_image.dart';
import '../../widgets/status_badge.dart';

class DetailPenghuniScreen extends StatefulWidget {
  final int kontrakId;

  const DetailPenghuniScreen({super.key, required this.kontrakId});

  @override
  State<DetailPenghuniScreen> createState() => _DetailPenghuniScreenState();
}

class _DetailPenghuniScreenState extends State<DetailPenghuniScreen> {
  bool _isActionBusy = false;
  String? _busyLabel;

  Future<void> _refresh(PenghuniProvider provider) => provider.fetchAll();

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? KostaraColors.error : null,
        ),
      );
  }

  Future<void> _runBusy(String label, Future<void> Function() action) async {
    if (_isActionBusy) return;
    setState(() {
      _isActionBusy = true;
      _busyLabel = label;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) _showMessage('Terjadi kesalahan. Silakan coba lagi.', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isActionBusy = false;
          _busyLabel = null;
        });
      }
    }
  }

  Future<bool> _confirm(String title, String message) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Ya, lanjutkan'),
          ),
        ],
      ),
    );
    return mounted && confirmed == true;
  }

  Future<void> _confirmPayment(
    PenghuniProvider provider,
    PembayaranModel payment, {
    required String status,
  }) async {
    final label = status == 'disetujui' ? 'Setujui' : 'Tolak';
    await _runBusy(label, () async {
      final confirmed = await _confirm(
        '$label pembayaran?',
        status == 'disetujui'
            ? 'Pembayaran ini akan ditandai sebagai disetujui.'
            : 'Pembayaran ini akan ditandai sebagai ditolak.',
      );
      if (!mounted || !confirmed) return;

      final dashboardProvider = context.read<DashboardProvider>();
      final unitProvider = status == 'disetujui'
          ? context.read<UnitProvider>()
          : null;
      final error = await provider.konfirmasiPembayaran(
        payment.id,
        statusKonfirmasi: status,
      );
      if (!mounted) return;
      if (error != null) {
        _showMessage(error, isError: true);
        return;
      }

      await dashboardProvider.fetchDashboard();
      if (!mounted) return;
      if (unitProvider != null) {
        await unitProvider.fetchUnits();
        if (!mounted) return;
      }
      _showMessage(
        status == 'disetujui'
            ? 'Pembayaran berhasil disetujui.'
            : 'Pembayaran berhasil ditolak.',
      );
    });
  }

  Future<void> _sharePrivatePdf(
    PenghuniProvider provider,
    String url, {
    required String filename,
    String? text,
    String? subject,
  }) async {
    await _runBusy(filename, () async {
      var downloadUrl = url;
      if (downloadUrl.contains('/pembayaran/') &&
          downloadUrl.contains('/kuitansi') &&
          !downloadUrl.contains('download=')) {
        downloadUrl += downloadUrl.contains('?') ? '&download=1' : '?download=1';
      }

      final bytes = await provider.fetchPrivateBytes(downloadUrl);
      if (!mounted) return;
      final error = await PdfShareHelper.shareOrDownloadPdf(
        bytes: bytes,
        filename: filename,
        text: text,
        subject: subject,
      );
      if (!mounted) return;
      _showMessage(error ?? 'PDF siap dibagikan atau diunduh.', isError: error != null);
    });
  }

  Future<void> _uploadAgreement(
    PenghuniProvider provider,
    KontrakModel kontrak,
  ) async {
    final label = kontrak.perjanjianUrl == null ? 'Unggah PDF Perjanjian' : 'Ganti PDF';
    await _runBusy(label, () async {
      final result = await PdfShareHelper.pickPdfBytes();
      if (!mounted || result == null) return;
      if (result.error != null) {
        _showMessage(result.error!, isError: true);
        return;
      }

      final error = await provider.uploadPerjanjianPdf(
        kontrak.id,
        bytes: result.bytes,
        filename: result.filename,
      );
      if (!mounted) return;
      _showMessage(
        error ?? 'Dokumen perjanjian berhasil diunggah.',
        isError: error != null,
      );
    });
  }

  Future<void> _generateRtPdf(
    PenghuniProvider provider,
    KontrakModel kontrak,
  ) async {
    final label = kontrak.pdfRtUrl == null ? 'Buat Bundel PDF' : 'Buat Ulang PDF';
    await _runBusy(label, () async {
      final result = await provider.generatePdfRt(kontrak.id);
      if (!mounted) return;
      _showMessage(
        result.error ?? 'Bundel PDF berhasil dibuat.',
        isError: result.error != null,
      );
    });
  }

  String _dateText(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value.isEmpty ? '-' : value;
    return '${parsed.day.toString().padLeft(2, '0')}/'
        '${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
  }

  String _paymentMethod(String raw) {
    final normalized = raw.trim().toLowerCase();
    if (normalized == 'cash' || normalized == 'tunai') return 'Cash';
    if (normalized == 'transfer') return 'Transfer';
    return raw.isEmpty ? '-' : raw;
  }

  Widget _sectionTitle(String title, {IconData? icon}) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 20, color: KostaraColors.deepOcean),
          const SizedBox(width: KostaraSpacing.sm),
        ],
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
      ],
    );
  }

  Widget _infoRow(String label, String value, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(child: Text(value.isEmpty ? '-' : value)),
          if (trailing != null) ...[
            const SizedBox(width: KostaraSpacing.sm),
            trailing,
          ],
        ],
      ),
    );
  }

  Widget _buildContractCard(KontrakModel kontrak) {
    final verif = kontrak.verifikasi;
    final penyewa = kontrak.user;
    final unit = kontrak.unit;
    final kodeUnit = unit?.kodeUnit ?? '-';

    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Ringkasan Kontrak & Penyewa', icon: Icons.assignment_outlined),
          const SizedBox(height: KostaraSpacing.md),
          _infoRow(
            'Unit',
            '$kodeUnit${unit?.namaUnit.isNotEmpty == true ? ' · ${unit!.namaUnit}' : ''}',
            trailing: StatusBadge(status: kontrak.statusKontrak),
          ),
          _infoRow('Nama penyewa', penyewa?.namaLengkap ?? '-'),
          _infoRow('Email', penyewa?.email ?? '-'),
          _infoRow('No. HP', penyewa?.noHp ?? '-'),
          _infoRow(
            'Masa sewa',
            '${_dateText(kontrak.tanggalMulai)} - ${_dateText(kontrak.tanggalSelesai)}',
          ),
          _infoRow('Harga kesepakatan', FormatHelper.rupiah(kontrak.hargaKesepakatan)),
          _infoRow('Skema bayar', kontrak.skemaBayar),
          if (verif != null) ...[
            const Divider(height: KostaraSpacing.xl),
            _infoRow('NIK', verif.nik),
            _infoRow('Pekerjaan', verif.pekerjaan),
            _infoRow('WA darurat', verif.noWaDarurat),
            _infoRow(
              'Verifikasi',
              '',
              trailing: StatusBadge(status: verif.statusVerifikasi),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIdentityCard(KontrakModel kontrak) {
    final verif = kontrak.verifikasi;
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Dokumen Identitas Privat', icon: Icons.verified_user_outlined),
          const SizedBox(height: KostaraSpacing.md),
          if (verif == null)
            const Text('Dokumen identitas belum tersedia untuk penyewa ini.')
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final width = (constraints.maxWidth - KostaraSpacing.md * 2) / 3;
                return Row(
                  children: [
                    _identityImage('Foto KTP', verif.fotoKtpUrl, width),
                    const SizedBox(width: KostaraSpacing.sm),
                    _identityImage('Foto KK', verif.fotoKkUrl, width),
                    const SizedBox(width: KostaraSpacing.sm),
                    _identityImage('Foto Wajah', verif.fotoWajahUrl, width),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _identityImage(String label, String? url, double width) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: KostaraSpacing.xs),
          PrivateImage(
            url: url,
            width: width,
            height: 104,
            label: label,
            enablePreview: true,
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard(
    PenghuniProvider provider,
    List<TagihanModel> tagihanList,
  ) {
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Tagihan & Konfirmasi Pembayaran', icon: Icons.receipt_long_outlined),
          const SizedBox(height: KostaraSpacing.md),
          if (tagihanList.isEmpty)
            const Text('Belum ada tagihan untuk kontrak ini.')
          else
            for (var index = 0; index < tagihanList.length; index++) ...[
              if (index > 0) const Divider(height: KostaraSpacing.xl),
              _buildInvoice(provider, tagihanList[index]),
            ],
        ],
      ),
    );
  }

  Widget _buildInvoice(PenghuniProvider provider, TagihanModel tagihan) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                tagihan.jenisTagihan,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            StatusBadge(status: tagihan.statusTagihan),
          ],
        ),
        _infoRow('Periode', tagihan.periode),
        _infoRow('Nominal', FormatHelper.rupiah(tagihan.nominal)),
        _infoRow('Total dibayar', FormatHelper.rupiah(tagihan.totalDibayar)),
        _infoRow('Sisa pembayaran', FormatHelper.rupiah(tagihan.sisaPembayaran)),
        _infoRow(
          'Jatuh tempo',
          tagihan.jatuhTempo == null ? '-' : _dateText(tagihan.jatuhTempo!.toIso8601String()),
        ),
        if (tagihan.pembayaran.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: KostaraSpacing.sm),
            child: Text(
              'Belum ada pembayaran.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          )
        else
          for (var index = 0; index < tagihan.pembayaran.length; index++) ...[
            if (index > 0) const Divider(height: KostaraSpacing.lg),
            _buildPayment(provider, tagihan.pembayaran[index]),
          ],
      ],
    );
  }

  Widget _buildPayment(PenghuniProvider provider, PembayaranModel payment) {
    final proofUrl = payment.buktiTransferUrl;
    final receiptUrl = payment.kuitansiUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text('Pembayaran', style: Theme.of(context).textTheme.titleSmall),
            ),
            StatusBadge(status: payment.statusKonfirmasi),
          ],
        ),
        _infoRow('Metode', _paymentMethod(payment.metodeBayar)),
        _infoRow('Nominal bayar', FormatHelper.rupiah(payment.nominalBayar)),
        if (payment.nomorKuitansi?.trim().isNotEmpty == true)
          _infoRow('Nomor kuitansi', payment.nomorKuitansi!),
        if (proofUrl != null && proofUrl.trim().isNotEmpty) ...[
          const SizedBox(height: KostaraSpacing.sm),
          Text('Bukti transfer', style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: KostaraSpacing.xs),
          PrivateImage(
            url: proofUrl,
            width: 132,
            height: 100,
            label: 'Bukti transfer',
            enablePreview: true,
          ),
        ],
        if (payment.statusKonfirmasi == 'menunggu') ...[
          const SizedBox(height: KostaraSpacing.md),
          Wrap(
            spacing: KostaraSpacing.sm,
            runSpacing: KostaraSpacing.sm,
            children: [
              KostaraPillButton(
                label: 'Setujui',
                icon: Icons.check_rounded,
                expand: false,
                isLoading: _isActionBusy && _busyLabel == 'Setujui',
                onPressed: _isActionBusy
                    ? null
                    : () => _confirmPayment(provider, payment, status: 'disetujui'),
              ),
              KostaraPillButton(
                label: 'Tolak',
                icon: Icons.close_rounded,
                outlined: true,
                expand: false,
                isLoading: _isActionBusy && _busyLabel == 'Tolak',
                onPressed: _isActionBusy
                    ? null
                    : () => _confirmPayment(provider, payment, status: 'ditolak'),
              ),
            ],
          ),
        ],
        if (payment.statusKonfirmasi == 'disetujui' && receiptUrl != null) ...[
          const SizedBox(height: KostaraSpacing.md),
          KostaraPillButton(
            label: 'Unduh / Bagikan Kuitansi',
            icon: Icons.share_outlined,
            isLoading: _isActionBusy && _busyLabel == 'kuitansi_${payment.id}.pdf',
            onPressed: _isActionBusy
                ? null
                : () => _sharePrivatePdf(
                    provider,
                    receiptUrl,
                    filename: 'kuitansi_${payment.id}.pdf',
                    subject: 'Kuitansi pembayaran Kostara',
                  ),
          ),
        ],
      ],
    );
  }

  Widget _buildAgreementCard(PenghuniProvider provider, KontrakModel kontrak) {
    final url = kontrak.perjanjianUrl;
    final uploadLabel = url == null ? 'Unggah PDF Perjanjian' : 'Ganti PDF';
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Dokumen Perjanjian Sewa', icon: Icons.description_outlined),
          const SizedBox(height: KostaraSpacing.sm),
          Text(url == null ? 'Dokumen belum diunggah.' : 'Dokumen sudah diunggah.'),
          if (url != null) ...[
            const SizedBox(height: KostaraSpacing.md),
            KostaraPillButton(
              label: 'Unduh / Bagikan Perjanjian',
              icon: Icons.download_outlined,
              isLoading: _isActionBusy && _busyLabel == 'perjanjian_${kontrak.id}.pdf',
              onPressed: _isActionBusy
                  ? null
                  : () => _sharePrivatePdf(
                      provider,
                      url,
                      filename: 'perjanjian_${kontrak.id}.pdf',
                      subject: 'Perjanjian sewa Kostara',
                    ),
            ),
          ],
          const SizedBox(height: KostaraSpacing.sm),
          KostaraPillButton(
            label: uploadLabel,
            icon: Icons.upload_file_outlined,
            outlined: true,
            isLoading: _isActionBusy && _busyLabel == uploadLabel,
            onPressed: _isActionBusy ? null : () => _uploadAgreement(provider, kontrak),
          ),
        ],
      ),
    );
  }

  Widget _buildRtBundleCard(PenghuniProvider provider, KontrakModel kontrak) {
    final url = kontrak.pdfRtUrl;
    final kodeUnit = kontrak.unit?.kodeUnit ?? 'unit';
    final namaPenyewa = kontrak.user?.namaLengkap ?? 'penyewa';
    final label = url == null ? 'Buat Bundel PDF' : 'Buat Ulang PDF';
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Bundel PDF Pak RT', icon: Icons.picture_as_pdf_outlined),
          const SizedBox(height: KostaraSpacing.sm),
          const Text(
            'Gabungkan foto KTP, KK, dan wajah menjadi 1 file PDF siap kirim ke Pak RT melalui WhatsApp.',
          ),
          const SizedBox(height: KostaraSpacing.md),
          KostaraPillButton(
            label: label,
            icon: Icons.auto_awesome_outlined,
            outlined: true,
            isLoading: _isActionBusy && _busyLabel == label,
            onPressed: _isActionBusy ? null : () => _generateRtPdf(provider, kontrak),
          ),
          if (url != null) ...[
            const SizedBox(height: KostaraSpacing.sm),
            KostaraPillButton(
              label: 'Bagikan PDF ke WA / Share',
              icon: Icons.share_outlined,
              isLoading: _isActionBusy && _busyLabel == 'bundel_rt_$kodeUnit.pdf',
              onPressed: _isActionBusy
                  ? null
                  : () => _sharePrivatePdf(
                      provider,
                      url,
                      filename: 'bundel_rt_$kodeUnit.pdf',
                      text:
                          'Mohon izin melaporkan data penghuni baru Kostara unit $kodeUnit atas nama $namaPenyewa.',
                      subject: 'Bundel data penghuni Kostara',
                    ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PenghuniProvider>();
    final kontrak = provider.kontrakList
        .where((item) => item.id == widget.kontrakId)
        .firstOrNull;
    final tagihanList = provider.tagihanByKontrak(widget.kontrakId);

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Penghuni')),
      body: RefreshIndicator(
        onRefresh: () => _refresh(provider),
        child: kontrak == null
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height * 0.65,
                    child: provider.errorMessage != null
                        ? KostaraStateView.error(
                            message: provider.errorMessage!,
                            onAction: () => provider.fetchAll(),
                          )
                        : KostaraStateView.empty(
                            title: provider.isLoading
                                ? 'Memuat detail penghuni'
                                : 'Detail kontrak belum tersedia',
                            message: provider.isLoading
                                ? 'Tunggu sebentar, data sedang dimuat.'
                                : 'Data kontrak tidak ditemukan. Coba muat ulang.',
                            actionLabel: provider.isLoading ? null : 'Coba Lagi',
                            onAction: provider.isLoading
                                ? null
                                : () => provider.fetchAll(),
                          ),
                  ),
                ],
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(KostaraSpacing.page),
                children: [
                  _buildContractCard(kontrak),
                  const SizedBox(height: KostaraSpacing.md),
                  _buildIdentityCard(kontrak),
                  const SizedBox(height: KostaraSpacing.md),
                  _buildPaymentCard(provider, tagihanList),
                  const SizedBox(height: KostaraSpacing.md),
                  _buildAgreementCard(provider, kontrak),
                  const SizedBox(height: KostaraSpacing.md),
                  _buildRtBundleCard(provider, kontrak),
                  const SizedBox(height: KostaraSpacing.xl),
                ],
              ),
      ),
    );
  }
}
