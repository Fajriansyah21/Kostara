import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kostara_admin/models/kontrak_model.dart';
import 'package:kostara_admin/models/pembayaran_model.dart';
import 'package:kostara_admin/models/tagihan_model.dart';
import 'package:kostara_admin/models/unit_model.dart';
import 'package:kostara_admin/models/user_model.dart';
import 'package:kostara_admin/models/verifikasi_model.dart';
import 'package:kostara_admin/services/pdf_generator_service.dart';

void main() {
  final generator = PdfGeneratorService();

  // Membuat fixture kontrak lengkap untuk pengujian pembuatan PDF
  KontrakModel buildKontrak() {
    const tenantUuid = '550e8400-e29b-41d4-a716-446655440099';
    return KontrakModel(
      id: 1,
      userId: tenantUuid,
      unitId: 2,
      tanggalMulai: '2026-01-01',
      tanggalSelesai: '2026-12-31',
      hargaKesepakatan: 12000000,
      skemaBayar: 'lunas',
      statusKontrak: 'aktif',
      user: const UserModel(
        id: tenantUuid,
        namaLengkap: 'Budi Santoso',
        email: 'budi@example.com',
        noHp: '081234567890',
        role: 'penyewa',
      ),
      verifikasi: const VerifikasiModel(
        id: 5,
        userId: tenantUuid,
        nik: '3201010101990001',
        pekerjaan: 'Karyawan Swasta',
        noWaDarurat: '081299998888',
        fotoKtpPath: '',
        fotoKkPath: '',
        fotoWajahPath: '',
        statusVerifikasi: 'disetujui',
      ),
      unit: UnitModel(
        id: 2,
        kodeUnit: 'A-02',
        namaUnit: 'Kamar Melati',
        hargaSewa: 1000000,
        fasilitas: 'Kamar mandi dalam, listrik token',
        deskripsi: 'Kamar bersih dengan ventilasi baik',
        status: 'terisi',
      ),
    );
  }

  // Pengujian pembuatan Bundel PDF Pak RT tanpa foto (memakai fallback ramah)
  test('buildBundelRtPdf menghasilkan bytes PDF valid', () async {
    final bytes = await generator.buildBundelRtPdf(kontrak: buildKontrak());

    expect(bytes, isNotEmpty);
    expect(ascii.decode(bytes.take(4).toList()), '%PDF');
  });

  // Pengujian pembuatan Kuitansi Digital PDF menghasilkan header %PDF yang valid
  test('buildKuitansiPdf menghasilkan bytes PDF valid', () async {
    final pembayaran = PembayaranModel(
      id: 10,
      tagihanId: 20,
      metodeBayar: 'transfer',
      nominalBayar: 1500000,
      buktiTransferPath: '',
      statusKonfirmasi: 'disetujui',
      nomorKuitansi: 'KWT/2026/001',
      tanggalBayar: DateTime(2026, 12, 1, 9, 30),
      confirmedAt: DateTime(2026, 12, 1, 10, 15),
    );
    const tagihan = TagihanModel(
      id: 20,
      kontrakId: 1,
      jenisTagihan: 'cicilan_sewa',
      periode: '2026-12',
      nominal: 1500000,
      statusTagihan: 'lunas',
      totalDibayar: 1500000,
      totalMenungguKonfirmasi: 0,
      sisaPembayaran: 0,
      namaPenyewa: 'Budi Santoso',
      noHpPenyewa: '081234567890',
      kodeUnit: 'A-02',
    );

    final bytes = await generator.buildKuitansiPdf(
      pembayaran: pembayaran,
      tagihan: tagihan,
      kontrak: buildKontrak(),
      namaAdmin: 'Pemilik Kostara',
    );

    expect(bytes, isNotEmpty);
    expect(ascii.decode(bytes.take(4).toList()), '%PDF');
  });
}
