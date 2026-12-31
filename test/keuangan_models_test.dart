import 'package:flutter_test/flutter_test.dart';
import 'package:kostara_admin/models/transaksi_keuangan_model.dart';

void main() {
  group('TransaksiKeuanganModel', () {
    test('mengurai nominal dari string dan angka', () {
      final dariString = TransaksiKeuanganModel.fromJson({
        'id': 1,
        'jenis': 'pemasukan',
        'kategori': 'sewa',
        'nominal': '1500000',
        'deskripsi': 'Sewa Januari',
        'tanggal': '2026-01-05',
        'pembayaran_id': null,
        'created_by': 7,
        'created_at': '2026-01-05 08:00:00',
      });
      expect(dariString.nominal, 1500000);
      expect(dariString.isManual, isTrue);

      final dariAngka = TransaksiKeuanganModel.fromJson({
        'id': 2,
        'jenis': 'pengeluaran',
        'kategori': 'tukang',
        'nominal': 250000,
        'deskripsi': 'Perbaikan AC',
        'tanggal': '2026-01-10',
        'pembayaran_id': 9,
        'created_by': 7,
        'created_at': '2026-01-10 09:00:00',
      });
      expect(dariAngka.nominal, 250000);
      expect(dariAngka.isManual, isFalse);
      expect(dariAngka.pembayaranId, 9);
    });

    test('fromJson menyimpan tanggal dan pembayaranId null', () {
      final model = TransaksiKeuanganModel.fromJson({
        'id': 3,
        'jenis': 'pemasukan',
        'kategori': 'lainnya',
        'nominal': '100000',
        'deskripsi': 'Donasi',
        'tanggal': '2026-02-01',
        'pembayaran_id': null,
        'created_by': 1,
        'created_at': null,
      });
      expect(model.tanggal, '2026-02-01');
      expect(model.pembayaranId, isNull);
      expect(model.createdAt, isNull);
      expect(model.isManual, isTrue);
    });
  });

  group('ArusKasResponse', () {
    test('menghitung keuntungan bersih dari pemasukan dan pengeluaran', () {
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
              'created_by': 1,
              'created_at': '2026-01-05 08:00:00',
            },
            {
              'id': 2,
              'jenis': 'pengeluaran',
              'kategori': 'tukang',
              'nominal': '2000000',
              'deskripsi': 'Listrik',
              'tanggal': '2026-01-12',
              'pembayaran_id': null,
              'created_by': 1,
              'created_at': '2026-01-12 09:00:00',
            },
          ],
        },
      });

      expect(response.periode, '2026-01');
      expect(response.pemasukan, 12000000);
      expect(response.pengeluaran, 4500000);
      expect(response.keuntunganBersih, 7500000);
      expect(response.keuntunganBersihTepat, isTrue);
      expect(response.items, hasLength(2));
      expect(response.items.first.jenis, 'pemasukan');
    });
  });
}
