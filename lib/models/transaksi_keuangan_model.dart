import '../core/format_helper.dart';

class TransaksiKeuanganModel {
  final int id;
  final String jenis;
  final String kategori;
  final double nominal;
  final String deskripsi;
  final String tanggal;
  final int? pembayaranId;
  final int createdBy;
  final DateTime? createdAt;

  const TransaksiKeuanganModel({
    required this.id,
    required this.jenis,
    required this.kategori,
    required this.nominal,
    required this.deskripsi,
    required this.tanggal,
    this.pembayaranId,
    required this.createdBy,
    this.createdAt,
  });

  bool get isManual => pembayaranId == null;

  factory TransaksiKeuanganModel.fromJson(Map<String, dynamic> json) {
    return TransaksiKeuanganModel(
      id: FormatHelper.toIntSafe(json['id']),
      jenis: json['jenis']?.toString() ?? '',
      kategori: json['kategori']?.toString() ?? '',
      nominal: FormatHelper.toDoubleSafe(json['nominal']),
      deskripsi: json['deskripsi']?.toString() ?? '',
      tanggal: json['tanggal']?.toString() ?? '',
      pembayaranId: json['pembayaran_id'] == null
          ? null
          : FormatHelper.toIntSafe(json['pembayaran_id']),
      createdBy: FormatHelper.toIntSafe(json['created_by'] ?? json['user_id']),
      createdAt: _parseDateTime(json['created_at']),
    );
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'jenis': jenis,
      'kategori': kategori,
      'nominal': nominal,
      'deskripsi': deskripsi,
      'tanggal': tanggal,
      'pembayaran_id': pembayaranId,
      'created_by': createdBy,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}

class ArusKasResponse {
  final String periode;
  final double pemasukan;
  final double pengeluaran;
  final double keuntunganBersih;
  final List<TransaksiKeuanganModel> items;

  const ArusKasResponse({
    required this.periode,
    required this.pemasukan,
    required this.pengeluaran,
    required this.keuntunganBersih,
    required this.items,
  });

  bool get keuntunganBersihTepat =>
      (pemasukan - pengeluaran - keuntunganBersih).abs() < 0.005;

  factory ArusKasResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : <String, dynamic>{};
    final ringkasan = data['ringkasan'] is Map<String, dynamic>
        ? data['ringkasan'] as Map<String, dynamic>
        : <String, dynamic>{};
    final rawItems = data['transaksi'] is List
        ? data['transaksi'] as List
        : <dynamic>[];

    return ArusKasResponse(
      periode: json['periode']?.toString() ?? '',
      pemasukan: FormatHelper.toDoubleSafe(ringkasan['total_pemasukan']),
      pengeluaran: FormatHelper.toDoubleSafe(ringkasan['total_pengeluaran']),
      keuntunganBersih: FormatHelper.toDoubleSafe(ringkasan['keuntungan_bersih']),
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map((e) => TransaksiKeuanganModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class GenerateSampahResult {
  final String periode;
  final int createdCount;
  final int skippedCount;
  final String message;

  const GenerateSampahResult({
    required this.periode,
    required this.createdCount,
    required this.skippedCount,
    required this.message,
  });

  factory GenerateSampahResult.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : <String, dynamic>{};
    return GenerateSampahResult(
      periode: data['periode']?.toString() ?? json['periode']?.toString() ?? '',
      createdCount: FormatHelper.toIntSafe(data['created_count']),
      skippedCount: FormatHelper.toIntSafe(data['skipped_count']),
      message: json['message']?.toString() ?? '',
    );
  }
}

class RemindWaResult {
  final int tagihanId;
  final String mode;
  final String waLink;
  final DateTime? reminderSentAt;
  final String message;

  const RemindWaResult({
    required this.tagihanId,
    required this.mode,
    required this.waLink,
    this.reminderSentAt,
    required this.message,
  });

  factory RemindWaResult.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : <String, dynamic>{};
    return RemindWaResult(
      tagihanId: FormatHelper.toIntSafe(data['tagihan_id'] ?? json['tagihan_id']),
      mode: data['mode']?.toString() ?? json['mode']?.toString() ?? '',
      waLink: data['wa_link']?.toString() ?? json['wa_link']?.toString() ?? '',
      reminderSentAt: _parseDateTime(
        data['reminder_sent_at'] ?? json['reminder_sent_at'],
      ),
      message: json['message']?.toString() ?? '',
    );
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
