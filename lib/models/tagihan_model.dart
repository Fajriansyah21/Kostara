import '../core/format_helper.dart';
import '../models/pembayaran_model.dart';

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

  factory TagihanModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? kontrakJson;
    if (json['kontrak'] is Map<String, dynamic>) {
      kontrakJson = json['kontrak'] as Map<String, dynamic>;
    }
    final userJson = kontrakJson?['user'];
    final unitJson = kontrakJson?['unit'];

    return TagihanModel(
      id: FormatHelper.toIntSafe(json['id']),
      kontrakId: FormatHelper.toIntSafe(json['kontrak_id']),
      jenisTagihan: json['jenis_tagihan']?.toString() ?? '',
      periode: json['periode']?.toString() ?? '',
      nominal: FormatHelper.toDoubleSafe(json['nominal']),
      jatuhTempo: _parseDateTime(json['jatuh_tempo']),
      statusTagihan: json['status_tagihan']?.toString() ?? '',
      reminderSentAt: _parseDateTime(json['reminder_sent_at']),
      totalDibayar: FormatHelper.toDoubleSafe(json['total_dibayar']),
      totalMenungguKonfirmasi:
          FormatHelper.toDoubleSafe(json['total_menunggu_konfirmasi']),
      sisaPembayaran: FormatHelper.toDoubleSafe(json['sisa_pembayaran']),
      pembayaran: (json['pembayaran'] as List<dynamic>?)
          ?.map((e) => PembayaranModel.fromJson(e as Map<String, dynamic>))
          .toList() ?? [],
      namaPenyewa: json['nama_penyewa']?.toString()
          ?? (userJson is Map ? userJson['nama_lengkap']?.toString() : null)
          ?? '',
      noHpPenyewa: json['no_hp']?.toString()
          ?? (userJson is Map ? userJson['no_hp']?.toString() : null)
          ?? '',
      kodeUnit: json['kode_unit']?.toString()
          ?? (unitJson is Map ? unitJson['kode_unit']?.toString() : null)
          ?? '',
    );
  }

  static DateTime? _parseDateTime(dynamic value) =>
      value == null ? null : DateTime.tryParse(value.toString());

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
