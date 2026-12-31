import 'package:flutter_test/flutter_test.dart';
import 'package:kostara_admin/models/dashboard_model.dart';

void main() {
  // Pengujian parsing DashboardModel dari struktur respons ringkasan Supabase
  test('DashboardModel memparsing seluruh field ringkasan dengan benar', () {
    final model = DashboardModel.fromApiResponse({
      'periode': '2026-12',
      'data': {
        'ringkasan_unit': {
          'total': 10,
          'terisi': 7,
          'kosong': 2,
          'menunggak': 1,
        },
        'pemasukan_bulan_ini': '7500000',
        'pengeluaran_bulan_ini': 1250000,
        'keuntungan_bersih': 6250000.0,
        'komplain_aktif': 3,
        'pembayaran_menunggu_konfirmasi': 2,
        'verifikasi_menunggu': 4,
      },
    });

    expect(model.periode, '2026-12');
    expect(model.totalUnit, 10);
    expect(model.terisi, 7);
    expect(model.kosong, 2);
    expect(model.menunggak, 1);
    expect(model.pemasukanBulanIni, 7500000.0);
    expect(model.pengeluaranBulanIni, 1250000.0);
    expect(model.keuntunganBersih, 6250000.0);
    expect(model.komplainAktif, 3);
    expect(model.pembayaranMenungguKonfirmasi, 2);
    expect(model.verifikasiMenunggu, 4);
  });

  // Pengujian nilai bawaan DashboardModel saat payload kosong atau parsial
  test('DashboardModel memakai nilai bawaan 0 saat field tidak tersedia', () {
    final model = DashboardModel.fromApiResponse({
      'periode': '2027-01',
      'data': <String, dynamic>{},
    });

    expect(model.periode, '2027-01');
    expect(model.totalUnit, 0);
    expect(model.terisi, 0);
    expect(model.kosong, 0);
    expect(model.menunggak, 0);
    expect(model.pemasukanBulanIni, 0.0);
    expect(model.pengeluaranBulanIni, 0.0);
    expect(model.keuntunganBersih, 0.0);
    expect(model.komplainAktif, 0);
    expect(model.pembayaranMenungguKonfirmasi, 0);
    expect(model.verifikasiMenunggu, 0);
  });
}
