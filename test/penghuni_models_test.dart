import 'package:flutter_test/flutter_test.dart';
import 'package:kostara_admin/models/kontrak_model.dart';
import 'package:kostara_admin/models/tagihan_model.dart';
import 'package:kostara_admin/models/verifikasi_model.dart';

void main() {
  group('VerifikasiModel', () {
    // Pengujian parsing UUID user_id, path bucket dokumen-privat, dan join PostgREST 'users'
    test(
      'mem-parsing UUID user_id, relasi users, dan path bucket dokumen-privat',
      () {
        const tenantUuid = '550e8400-e29b-41d4-a716-446655440000';
        final model = VerifikasiModel.fromJson({
          'id': 8,
          'user_id': tenantUuid,
          'nik': '3201010101990001',
          'pekerjaan': 'Karyawan Swasta',
          'no_wa_darurat': '081234567890',
          'foto_ktp_path': 'ktp/$tenantUuid/ktp_1735600000.jpg',
          'foto_kk_path': 'kk/$tenantUuid/kk_1735600000.jpg',
          'foto_wajah_path': 'wajah/$tenantUuid/wajah_1735600000.jpg',
          'status_verifikasi': 'menunggu',
          'users': {
            'id': tenantUuid,
            'nama_lengkap': 'Budi Santoso',
            'email': 'budi@example.com',
            'no_hp': '081200001111',
            'role': 'penyewa',
          },
        });

        expect(model.userId, tenantUuid);
        expect(model.fotoKtpUrl, 'ktp/$tenantUuid/ktp_1735600000.jpg');
        expect(model.fotoKkUrl, 'kk/$tenantUuid/kk_1735600000.jpg');
        expect(model.fotoWajahUrl, 'wajah/$tenantUuid/wajah_1735600000.jpg');
        expect(model.user?.namaLengkap, 'Budi Santoso');
        expect(model.isMenunggu, isTrue);
      },
    );
  });

  group('KontrakModel', () {
    // Pengujian parsing defensif relasi verifikasi_penyewa berbentuk List dari PostgREST
    test(
      'mem-parsing relasi PostgREST users, verifikasi_penyewa List, dan unit_kontrakan',
      () {
        const tenantUuid = '660e8400-e29b-41d4-a716-446655440001';
        final model = KontrakModel.fromJson({
          'id': 12,
          'user_id': tenantUuid,
          'unit_id': 3,
          'tanggal_mulai': '2026-01-01',
          'tanggal_selesai': '2026-12-31',
          'harga_kesepakatan': '12000000',
          'skema_bayar': 'lunas',
          'dokumen_perjanjian_path':
              'perjanjian/$tenantUuid/perjanjian_1735600000.pdf',
          'pdf_rt_path': 'pdf_rt/$tenantUuid/rt_1735600000.pdf',
          'status_kontrak': 'aktif',
          'users': {
            'id': tenantUuid,
            'nama_lengkap': 'Siti Aminah',
            'role': 'penyewa',
            'verifikasi_penyewa': [
              {
                'id': 9,
                'user_id': tenantUuid,
                'nik': '3201010101990002',
                'status_verifikasi': 'disetujui',
                'foto_ktp_path': 'ktp/$tenantUuid/ktp_1.jpg',
              },
            ],
          },
          'unit_kontrakan': {
            'id': 3,
            'kode_unit': 'A-03',
            'nama_unit': 'Kamar Melati',
            'harga_sewa_tahunan': 12000000,
            'status': 'terisi',
          },
        });

        expect(model.userId, tenantUuid);
        expect(model.verifikasi?.nik, '3201010101990002');
        expect(model.unit?.kodeUnit, 'A-03');
        expect(
          model.perjanjianUrl,
          'perjanjian/$tenantUuid/perjanjian_1735600000.pdf',
        );
        expect(model.pdfRtUrl, 'pdf_rt/$tenantUuid/rt_1735600000.pdf');
      },
    );
  });

  group('TagihanModel', () {
    // Pengujian parsing pembayaran bersarang dan perhitungan agregat saat server tidak mengirim total
    test(
      'menghitung total dibayar, menunggu, dan sisa pembayaran dari pembayaran bersarang',
      () {
        const adminUuid = '770e8400-e29b-41d4-a716-446655440002';
        final model = TagihanModel.fromJson({
          'id': 21,
          'kontrak_id': 12,
          'jenis_tagihan': 'cicilan_sewa',
          'periode': '2026-12',
          'nominal': '1500000',
          'status_tagihan': 'sebagian',
          'pembayaran': [
            {
              'id': 3,
              'tagihan_id': 21,
              'nominal_bayar': '500000',
              'status_konfirmasi': 'disetujui',
              'confirmed_by': adminUuid,
              'bukti_transfer_path': 'bukti_bayar/u1/bukti_1.jpg',
            },
            {
              'id': 4,
              'tagihan_id': 21,
              'nominal_bayar': '250000',
              'status_konfirmasi': 'menunggu',
              'bukti_transfer_path': 'bukti_bayar/u1/bukti_2.jpg',
            },
          ],
          'kontrak_sewa': {
            'id': 12,
            'users': {'nama_lengkap': 'Siti Aminah', 'no_hp': '08123456789'},
            'unit_kontrakan': {'kode_unit': 'A-03', 'nama_unit': 'Kamar A3'},
          },
        });

        expect(model.pembayaran, hasLength(2));
        expect(model.pembayaran.first.confirmedBy, adminUuid);
        expect(
          model.pembayaran.first.buktiTransferUrl,
          'bukti_bayar/u1/bukti_1.jpg',
        );
        expect(model.totalDibayar, 500000);
        expect(model.totalMenungguKonfirmasi, 250000);
        expect(model.sisaPembayaran, 1000000);
        expect(model.namaPenyewa, 'Siti Aminah');
        expect(model.kodeUnit, 'A-03');
      },
    );
  });
}
