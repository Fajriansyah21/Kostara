import '../core/format_helper.dart';
import '../models/pembayaran_model.dart';

// Model data tagihan sewa dan sampah sesuai tabel public.tagihan di Supabase
class TagihanModel {
  final int id;
  final int kontrakId;
  final String jenisTagihan;
  final String periode;
  final double nominal;
  final DateTime? jatuhTempo;
  final String statusTagihan;
  final DateTime? reminderSentAt;
  final double totalDibayar;
  final double totalMenungguKonfirmasi;
  final double sisaPembayaran;
  final List<PembayaranModel> pembayaran;
  final String namaPenyewa;
  final String noHpPenyewa;
  final String kodeUnit;

  const TagihanModel({
    required this.id,
    required this.kontrakId,
    required this.jenisTagihan,
    required this.periode,
    required this.nominal,
    this.jatuhTempo,
    required this.statusTagihan,
    this.reminderSentAt,
    required this.totalDibayar,
    required this.totalMenungguKonfirmasi,
    required this.sisaPembayaran,
    this.pembayaran = const [],
    required this.namaPenyewa,
    required this.noHpPenyewa,
    required this.kodeUnit,
  });

  // Mengurai respons Supabase/PostgREST dan menghitung agregat pembayaran jika belum dikirim server
  factory TagihanModel.fromJson(Map<String, dynamic> json) {
    final kontrakJson = _asJsonMap(json['kontrak_sewa'] ?? json['kontrak']);
    final userJson = _asJsonMap(kontrakJson?['users'] ?? kontrakJson?['user']);
    final unitJson = _asJsonMap(
      kontrakJson?['unit_kontrakan'] ?? kontrakJson?['unit'],
    );
    final rawPembayaran =
        (json['pembayaran'] ?? json['pembayarans']) as List<dynamic>? ??
        const [];
    final pembayaranList = rawPembayaran
        .whereType<Map>()
        .map((e) => PembayaranModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final nominal = FormatHelper.toDoubleSafe(json['nominal']);

    // Menghitung total disetujui dan menunggu dari daftar pembayaran bersarang sebagai cadangan
    final computedDibayar = pembayaranList
        .where((p) => p.statusKonfirmasi == 'disetujui')
        .fold<double>(0, (sum, p) => sum + p.nominalBayar);
    final computedMenunggu = pembayaranList
        .where((p) => p.statusKonfirmasi == 'menunggu')
        .fold<double>(0, (sum, p) => sum + p.nominalBayar);

    final totalDibayar = json['total_dibayar'] != null
        ? FormatHelper.toDoubleSafe(json['total_dibayar'])
        : computedDibayar;
    final totalMenungguKonfirmasi = json['total_menunggu_konfirmasi'] != null
        ? FormatHelper.toDoubleSafe(json['total_menunggu_konfirmasi'])
        : computedMenunggu;
    final calculatedSisa = nominal - totalDibayar;
    final sisaPembayaran = json['sisa_pembayaran'] != null
        ? FormatHelper.toDoubleSafe(json['sisa_pembayaran'])
        : (calculatedSisa < 0 ? 0.0 : calculatedSisa);

    return TagihanModel(
      id: FormatHelper.toIntSafe(json['id']),
      kontrakId: FormatHelper.toIntSafe(json['kontrak_id']),
      jenisTagihan: json['jenis_tagihan']?.toString() ?? '',
      periode: json['periode']?.toString() ?? '',
      nominal: nominal,
      jatuhTempo: _parseDateTime(json['jatuh_tempo']),
      statusTagihan: json['status_tagihan']?.toString() ?? '',
      reminderSentAt: _parseDateTime(json['reminder_sent_at']),
      totalDibayar: totalDibayar,
      totalMenungguKonfirmasi: totalMenungguKonfirmasi,
      sisaPembayaran: sisaPembayaran,
      pembayaran: pembayaranList,
      namaPenyewa: json['nama_penyewa']?.toString() ??
          userJson?['nama_lengkap']?.toString() ??
          '',
      noHpPenyewa:
          json['no_hp']?.toString() ?? userJson?['no_hp']?.toString() ?? '',
      kodeUnit: json['kode_unit']?.toString() ??
          unitJson?['kode_unit']?.toString() ??
          '',
    );
  }

  // Mengonversi objek relasi PostgREST menjadi Map<String, dynamic> secara aman
  static Map<String, dynamic>? _asJsonMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  static DateTime? _parseDateTime(dynamic value) =>
      value == null ? null : DateTime.tryParse(value.toString());

  // Mengubah model kembali menjadi Map JSON untuk serialisasi
  Map<String, dynamic> toJson() => {
    'id': id,
    'kontrak_id': kontrakId,
    'jenis_tagihan': jenisTagihan,
    'periode': periode,
    'nominal': nominal,
    'jatuh_tempo': jatuhTempo?.toIso8601String(),
    'status_tagihan': statusTagihan,
    'reminder_sent_at': reminderSentAt?.toIso8601String(),
    'total_dibayar': totalDibayar,
    'total_menunggu_konfirmasi': totalMenungguKonfirmasi,
    'sisa_pembayaran': sisaPembayaran,
    'pembayaran': pembayaran.map((e) => e.toJson()).toList(),
    'nama_penyewa': namaPenyewa,
    'no_hp': noHpPenyewa,
    'kode_unit': kodeUnit,
  };
}
