import 'package:flutter_test/flutter_test.dart';
import 'package:kostara_admin/models/transaksi_keuangan_model.dart';

void main() {
  group('TransaksiKeuanganModel', () {
    // Pengujian parsing UUID created_by, relasi 'creator'/'users', dan pemotongan format tanggal
    test('mengurai nominal, UUID created_by, relasi creator, dan tanggal', () {
      const adminUuid = '11111111-2222-3333-4444-555555555555';
      final dariCreator = TransaksiKeuanganModel.fromJson({
        'id': 1,
        'jenis': 'pemasukan',
        'kategori': 'sewa',
        'nominal': '1500000',
        'deskripsi': 'Sewa Januari',
        'tanggal': '2026-01-05T08:00:00Z',
        'pembayaran_id': null,
        'created_by': adminUuid,
        'creator': {
          'id': adminUuid,
          'nama_lengkap': 'Admin Kostara',
          'role': 'admin',
        },
        'created_at': '2026-01-05T08:00:00Z',
      });
      expect(dariCreator.nominal, 1500000);
      expect(dariCreator.createdBy, adminUuid);
      expect(dariCreator.creator?.namaLengkap, 'Admin Kostara');
      expect(dariCreator.tanggal, '2026-01-05');
      expect(dariCreator.isManual, isTrue);

      final dariFallbackUsers = TransaksiKeuanganModel.fromJson({
        'id': 2,
        'jenis': 'pengeluaran',
        'kategori': 'tukang',
        'nominal': 250000,
        'deskripsi': 'Perbaikan AC',
        'tanggal': '2026-01-10',
        'pembayaran_id': 9,
        'created_by': adminUuid,
        'users': {
          'id': adminUuid,
          'nama_lengkap': 'Pemilik Kostara',
          'role': 'admin',
        },
      });
      expect(dariFallbackUsers.nominal, 250000);
      expect(dariFallbackUsers.creator?.namaLengkap, 'Pemilik Kostara');
      expect(dariFallbackUsers.isManual, isFalse);
      expect(dariFallbackUsers.pembayaranId, 9);
    });

    // Pengujian nilai nullable pada transaksi manual
    test('fromJson menyimpan tanggal dan pembayaranId null', () {
      const adminUuid = '99999999-2222-3333-4444-555555555555';
      final model = TransaksiKeuanganModel.fromJson({
        'id': 3,
        'jenis': 'pemasukan',
        'kategori': 'lainnya',
        'nominal': '100000',
        'deskripsi': 'Donasi',
        'tanggal': '2026-02-01',
        'pembayaran_id': null,
        'created_by': adminUuid,
        'created_at': null,
      });
      expect(model.tanggal, '2026-02-01');
      expect(model.createdBy, adminUuid);
      expect(model.pembayaranId, isNull);
      expect(model.createdAt, isNull);
      expect(model.isManual, isTrue);
    });
  });

  group('ArusKasResponse', () {
    // Pengujian ringkasan eksplisit dan perhitungan otomatis dari daftar transaksi
    test('menghitung keuntungan bersih dari pemasukan dan pengeluaran', () {
      const adminUuid = '11111111-2222-3333-4444-555555555555';
      final response = ArusKasResponse.fromJson({
        'status': 'success',
        'periode': '2026-01',
        'data': {
          'ringkasan': {
            'total_pemasukan': '12000000',
            'total_pengeluaran': '4500000',
            'keuntungan_bersih': '7500000',
          },
          'transaksi': [
            {
              'id': 1,
              'jenis': 'pemasukan',
              'kategori': 'sewa',
              'nominal': 5000000,
              'deskripsi': 'Sewa A',
              'tanggal': '2026-01-05',
              'pembayaran_id': null,
              'created_by': adminUuid,
            },
            {
              'id': 2,
              'jenis': 'pengeluaran',
              'kategori': 'tukang',
              'nominal': '2000000',
              'deskripsi': 'Listrik',
              'tanggal': '2026-01-12',
              'pembayaran_id': null,
              'created_by': adminUuid,
            },
          ],
        },
      });

      expect(response.periode, '2026-01');
      expect(response.totalPemasukan, 12000000);
      expect(response.totalPengeluaran, 4500000);
      expect(response.keuntunganBersih, 7500000);
      expect(response.keuntunganBersihTepat, isTrue);
      expect(response.items, hasLength(2));
    });

    test('menghitung ringkasan otomatis saat key ringkasan kosong', () {
      const adminUuid = '11111111-2222-3333-4444-555555555555';
      final response = ArusKasResponse.fromJson({
        'periode': '2026-12',
        'data': {
          'transaksi': [
            {
              'id': 1,
              'jenis': 'pemasukan',
              'kategori': 'sampah',
              'nominal': 30000,
              'deskripsi': 'Sampah Desember',
              'tanggal': '2026-12-01',
              'created_by': adminUuid,
            },
            {
              'id': 2,
              'jenis': 'pengeluaran',
              'kategori': 'cat',
              'nominal': 10000,
              'deskripsi': 'Cat tembok',
              'tanggal': '2026-12-02',
              'created_by': adminUuid,
            },
          ],
        },
      });

      expect(response.totalPemasukan, 30000);
      expect(response.totalPengeluaran, 10000);
      expect(response.keuntunganBersih, 20000);
    });
  });
}
