import '../core/format_helper.dart';

// Model ringkasan data dashboard admin dari tabel-tabel Supabase
class DashboardModel {
  final String periode;
  final int totalUnit;
  final int terisi;
  final int kosong;
  final int menunggak;
  final double pemasukanBulanIni;
  final double pengeluaranBulanIni;
  final double keuntunganBersih;
  final int komplainAktif;
  final int pembayaranMenungguKonfirmasi;
  final int verifikasiMenunggu;

  const DashboardModel({
    required this.periode,
    required this.totalUnit,
    required this.terisi,
    required this.kosong,
    required this.menunggak,
    required this.pemasukanBulanIni,
    required this.pengeluaranBulanIni,
    required this.keuntunganBersih,
    required this.komplainAktif,
    required this.pembayaranMenungguKonfirmasi,
    this.verifikasiMenunggu = 0,
  });

  // Mengurai respons ringkasan dashboard menjadi instance DashboardModel yang aman terhadap tipe data
  factory DashboardModel.fromApiResponse(Map<String, dynamic> root) {
    final data = root['data'] as Map<String, dynamic>? ?? {};
    final ringkasan = data['ringkasan_unit'] as Map<String, dynamic>? ?? {};

    return DashboardModel(
      periode: (root['periode'] ?? FormatHelper.periodeSekarang()).toString(),
      totalUnit: FormatHelper.toIntSafe(ringkasan['total']),
      terisi: FormatHelper.toIntSafe(ringkasan['terisi']),
      kosong: FormatHelper.toIntSafe(ringkasan['kosong']),
      menunggak: FormatHelper.toIntSafe(ringkasan['menunggak']),
      pemasukanBulanIni: FormatHelper.toDoubleSafe(data['pemasukan_bulan_ini']),
      pengeluaranBulanIni: FormatHelper.toDoubleSafe(
        data['pengeluaran_bulan_ini'],
      ),
      keuntunganBersih: FormatHelper.toDoubleSafe(data['keuntungan_bersih']),
      komplainAktif: FormatHelper.toIntSafe(data['komplain_aktif']),
      pembayaranMenungguKonfirmasi: FormatHelper.toIntSafe(
        data['pembayaran_menunggu_konfirmasi'],
      ),
      verifikasiMenunggu: FormatHelper.toIntSafe(data['verifikasi_menunggu']),
    );
  }
}
