import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/format_helper.dart';
import '../models/kontrak_model.dart';
import '../models/pembayaran_model.dart';
import '../models/tagihan_model.dart';

// Service pembuat berkas PDF murni Dart (Bundel Pak RT & Kuitansi Digital) tanpa font eksternal
class PdfGeneratorService {
  // Palet warna Kostara untuk konsistensi tampilan dokumen cetak
  static const PdfColor _deepOcean = PdfColor.fromInt(0xFF3A4F66);
  static const PdfColor _softTaupe = PdfColor.fromInt(0xFFB7B1A6);
  static const PdfColor _warmIvory = PdfColor.fromInt(0xFFF3EFE6);
  static const PdfColor _sandyBeige = PdfColor.fromInt(0xFFD8C6A6);
  static const PdfColor _mutedText = PdfColor.fromInt(0xFF5D6670);

  // Membuat Bundel PDF Laporan Warga Baru untuk Pak RT berisi data penyewa, kontrak, dan lampiran identitas
  Future<Uint8List> buildBundelRtPdf({
    required KontrakModel kontrak,
    Uint8List? ktpBytes,
    Uint8List? kkBytes,
    Uint8List? wajahBytes,
  }) async {
    final doc = pw.Document();
    final user = kontrak.user;
    final verif = kontrak.verifikasi;
    final unit = kontrak.unit;
    final tanggalCetak = _formatDateTimeId(DateTime.now());

    // Halaman 1: Kop surat laporan warga baru, data penyewa, dan ringkasan kontrak
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _buildHeaderBanner(
              title: 'LAPORAN WARGA BARU - KOSTARA',
              subtitle: 'Dokumen Pelaporan Penghuni untuk Ketua RT',
              rightText: 'Dicetak: $tanggalCetak',
            ),
            pw.SizedBox(height: 18),
            _buildSectionCard(
              title: 'Data Lengkap Penyewa',
              rows: [
                ('Nama Lengkap', _fallbackText(user?.namaLengkap)),
                ('NIK', _fallbackText(verif?.nik)),
                ('Email', _fallbackText(user?.email)),
                ('No. HP / WhatsApp', _fallbackText(user?.noHp)),
                ('Pekerjaan', _fallbackText(verif?.pekerjaan)),
                ('No. WA Darurat', _fallbackText(verif?.noWaDarurat)),
              ],
            ),
            pw.SizedBox(height: 14),
            _buildSectionCard(
              title: 'Data Kontrak Sewa',
              rows: [
                (
                  'Unit Kontrakan',
                  '${_fallbackText(unit?.kodeUnit)} - ${_fallbackText(unit?.namaUnit)}',
                ),
                ('Tanggal Mulai', _formatDateString(kontrak.tanggalMulai)),
                ('Tanggal Selesai', _formatDateString(kontrak.tanggalSelesai)),
                (
                  'Harga Kesepakatan',
                  FormatHelper.rupiah(kontrak.hargaKesepakatan),
                ),
                ('Skema Pembayaran', _fallbackText(kontrak.skemaBayar)),
                ('Status Kontrak', _fallbackText(kontrak.statusKontrak)),
              ],
            ),
            pw.Spacer(),
            pw.Divider(color: _softTaupe),
            pw.SizedBox(height: 4),
            pw.Text(
              'Dokumen ini dibuat secara digital oleh sistem Kostara sebagai lampiran pelaporan warga baru.',
              style: const pw.TextStyle(fontSize: 9, color: _mutedText),
            ),
          ],
        ),
      ),
    );

    // Halaman 2: Lampiran foto identitas (KTP, KK, Foto Wajah) dengan penanganan aman jika format tidak didukung
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _buildHeaderBanner(
              title: 'LAMPIRAN DOKUMEN IDENTITAS',
              // Generator PDF memakai tanda hubung ASCII agar kompatibel dengan Helvetica
              subtitle:
                  '${_fallbackText(user?.namaLengkap)} - Unit ${_fallbackText(unit?.kodeUnit)}',
              rightText: 'Dicetak: $tanggalCetak',
            ),
            pw.SizedBox(height: 16),
            _buildImageBox(label: 'Foto KTP', bytes: ktpBytes, height: 195),
            pw.SizedBox(height: 14),
            _buildImageBox(
              label: 'Foto Kartu Keluarga (KK)',
              bytes: kkBytes,
              height: 195,
            ),
            pw.SizedBox(height: 14),
            _buildImageBox(
              label: 'Foto Wajah Penyewa',
              bytes: wajahBytes,
              height: 170,
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }

  // Membuat Kuitansi Pembayaran Digital beraksen Deep Ocean dan Soft Taupe
  Future<Uint8List> buildKuitansiPdf({
    required PembayaranModel pembayaran,
    required TagihanModel tagihan,
    required KontrakModel kontrak,
    required String namaAdmin,
  }) async {
    final doc = pw.Document();
    final user = kontrak.user;
    final unit = kontrak.unit;
    final nomorKuitansi = _fallbackText(
      pembayaran.nomorKuitansi,
      fallback: 'KWT-${pembayaran.id}',
    );
    final namaPenyewa = _fallbackText(
      user?.namaLengkap,
      fallback: _fallbackText(tagihan.namaPenyewa),
    );
    final kontakPenyewa = <String>[
      if (user?.noHp?.trim().isNotEmpty == true) user!.noHp!.trim(),
      if (user?.email?.trim().isNotEmpty == true) user!.email!.trim(),
      if ((user?.noHp?.trim().isEmpty ?? true) &&
          tagihan.noHpPenyewa.trim().isNotEmpty)
        tagihan.noHpPenyewa.trim(),
    ].join(' / ');
    final kodeUnit = _fallbackText(
      unit?.kodeUnit,
      fallback: _fallbackText(tagihan.kodeUnit),
    );
    final namaUnit = _fallbackText(unit?.namaUnit, fallback: 'Unit Kontrakan');
    final jenisTagihan = tagihan.jenisTagihan
        .replaceAll('_', ' ')
        .toUpperCase();
    final metodeBayar = pembayaran.metodeBayar.toUpperCase();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => pw.Container(
          padding: const pw.EdgeInsets.all(22),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _softTaupe, width: 1.5),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
          ),
          child: pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              _buildHeaderBanner(
                title: 'KUITANSI PEMBAYARAN DIGITAL - KOSTARA',
                subtitle: 'Bukti Pembayaran Sah & Terkonfirmasi',
                rightText: 'No. $nomorKuitansi',
              ),
              pw.SizedBox(height: 18),
              _buildSectionCard(
                title: 'Rincian Pembayaran',
                rows: [
                  (
                    'Sudah Diterima Dari',
                    kontakPenyewa.isEmpty
                        ? namaPenyewa
                        : '$namaPenyewa ($kontakPenyewa)',
                  ),
                  ('Unit Kontrakan', '$kodeUnit - $namaUnit'),
                  // Generator PDF memakai pemisah ASCII agar hasil cetak tidak memicu warning Unicode
                  (
                    'Untuk Pembayaran',
                    '$jenisTagihan - Periode ${tagihan.periode}',
                  ),
                  ('Metode Pembayaran', metodeBayar),
                  (
                    'Tanggal Bayar',
                    pembayaran.tanggalBayar == null
                        ? '-'
                        : _formatDateTimeId(pembayaran.tanggalBayar!),
                  ),
                  (
                    'Tanggal Konfirmasi',
                    pembayaran.confirmedAt == null
                        ? '-'
                        : _formatDateTimeId(pembayaran.confirmedAt!),
                  ),
                  ('Status', 'LUNAS / TERKONFIRMASI'),
                ],
              ),
              pw.SizedBox(height: 16),
              // Kotak sorotan nominal pembayaran yang telah diterima
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: pw.BoxDecoration(
                  color: _warmIvory,
                  border: pw.Border.all(color: _deepOcean, width: 1.2),
                  borderRadius: const pw.BorderRadius.all(
                    pw.Radius.circular(8),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Nominal Diterima',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: _deepOcean,
                      ),
                    ),
                    pw.Text(
                      FormatHelper.rupiah(pembayaran.nominalBayar),
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: _deepOcean,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 36),
              // Area tanda tangan 2 kolom untuk penyewa dan pengelola Kostara
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  _buildSignatureBox(label: 'Penyewa', name: namaPenyewa),
                  _buildSignatureBox(
                    label: 'Pengelola Kostara',
                    name: _fallbackText(namaAdmin, fallback: 'Admin Kostara'),
                  ),
                ],
              ),
              pw.SizedBox(height: 18),
              pw.Divider(color: _softTaupe),
              pw.SizedBox(height: 4),
              pw.Text(
                'Kuitansi ini diterbitkan secara elektronik dan sah tanpa tanda tangan basah.',
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 9, color: _mutedText),
              ),
            ],
          ),
        ),
      ),
    );

    return doc.save();
  }

  // Membuat banner header dokumen dengan aksen Deep Ocean
  pw.Widget _buildHeaderBanner({
    required String title,
    required String subtitle,
    required String rightText,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: const pw.BoxDecoration(
        color: _deepOcean,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  title,
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: _warmIvory,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  subtitle,
                  style: const pw.TextStyle(fontSize: 9, color: _sandyBeige),
                ),
              ],
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Text(
            rightText,
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              color: _warmIvory,
            ),
          ),
        ],
      ),
    );
  }

  // Membuat tabel detail berbingkai rapi dengan judul bagian
  pw.Widget _buildSectionCard({
    required String title,
    required List<(String, String)> rows,
  }) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _softTaupe),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: const pw.BoxDecoration(
              color: _warmIvory,
              borderRadius: pw.BorderRadius.only(
                topLeft: pw.Radius.circular(7),
                topRight: pw.Radius.circular(7),
              ),
            ),
            child: pw.Text(
              title,
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
                color: _deepOcean,
              ),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(12),
            child: pw.Table(
              columnWidths: const {
                0: pw.FlexColumnWidth(1.3),
                1: pw.FlexColumnWidth(2.4),
              },
              children: rows
                  .map(
                    (row) => pw.TableRow(
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(vertical: 4),
                          child: pw.Text(
                            row.$1,
                            style: const pw.TextStyle(
                              fontSize: 10,
                              color: _mutedText,
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(vertical: 4),
                          child: pw.Text(
                            ': ${row.$2}',
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.black,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  // Menampilkan bingkai foto identitas secara defensif agar format tak didukung tidak menyebabkan crash
  pw.Widget _buildImageBox({
    required String label,
    required Uint8List? bytes,
    required double height,
  }) {
    pw.Widget content;
    if (bytes == null || bytes.isEmpty) {
      content = pw.Text(
        'Lampiran $label belum tersedia.',
        style: const pw.TextStyle(fontSize: 10, color: _mutedText),
      );
    } else {
      try {
        final image = pw.MemoryImage(bytes);
        content = pw.Image(image, fit: pw.BoxFit.contain);
      } catch (_) {
        content = pw.Text(
          'Format gambar $label tidak dapat dirender otomatis ke PDF.',
          style: const pw.TextStyle(fontSize: 10, color: _mutedText),
        );
      }
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _softTaupe),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: _deepOcean,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Container(
            width: double.infinity,
            height: height,
            alignment: pw.Alignment.center,
            decoration: const pw.BoxDecoration(
              color: _warmIvory,
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
            ),
            child: content,
          ),
        ],
      ),
    );
  }

  // Membuat kolom tanda tangan sederhana
  pw.Widget _buildSignatureBox({required String label, required String name}) {
    return pw.Column(
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 10, color: _mutedText),
        ),
        pw.SizedBox(height: 44),
        pw.Container(width: 130, height: 1, color: _softTaupe),
        pw.SizedBox(height: 4),
        pw.Text(
          name,
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
            color: _deepOcean,
          ),
        ),
      ],
    );
  }

  // Menformat tanggal String YYYY-MM-DD menjadi DD/MM/YYYY
  String _formatDateString(String raw) {
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return _fallbackText(raw);
    return '${parsed.day.toString().padLeft(2, '0')}/'
        '${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
  }

  // Menformat objek DateTime menjadi DD/MM/YYYY HH:mm
  String _formatDateTimeId(DateTime dt) {
    final local = dt.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  // Mengembalikan nilai cadangan bila teks kosong atau null
  String _fallbackText(String? value, {String fallback = '-'}) {
    final cleaned = value?.trim() ?? '';
    return cleaned.isEmpty ? fallback : cleaned;
  }
}
