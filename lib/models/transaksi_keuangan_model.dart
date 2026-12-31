import '../core/format_helper.dart';
import 'user_model.dart';

// Model data transaksi arus kas sesuai tabel public.transaksi_keuangan di Supabase
class TransaksiKeuanganModel {
  final int id;
  final String jenis;
  final String kategori;
  final double nominal;
  final String deskripsi;
  final String tanggal;
  final int? pembayaranId;
  final String createdBy;
  final UserModel? creator;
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
    this.creator,
    this.createdAt,
  });

  // Penanda transaksi input manual (pembayaran_id kosong) sehingga boleh diedit/dihapus
  bool get isManual => pembayaranId == null;

  // Mengurai respons Supabase/PostgREST menjadi TransaksiKeuanganModel dengan created_by UUID String
  factory TransaksiKeuanganModel.fromJson(Map<String, dynamic> json) {
    final creatorMap = _asJsonMap(json['creator'] ?? json['users']);
    final rawTanggal = json['tanggal']?.toString() ?? '';

    return TransaksiKeuanganModel(
      id: FormatHelper.toIntSafe(json['id']),
      jenis: json['jenis']?.toString() ?? '',
      kategori: json['kategori']?.toString() ?? '',
      nominal: FormatHelper.toDoubleSafe(json['nominal']),
      deskripsi: json['deskripsi']?.toString() ?? '',
      tanggal: _normalizeTanggal(rawTanggal),
      pembayaranId: json['pembayaran_id'] == null
          ? null
          : FormatHelper.toIntSafe(json['pembayaran_id']),
      createdBy: (json['created_by'] ?? json['user_id'] ?? '').toString(),
      creator: creatorMap == null ? null : UserModel.fromJson(creatorMap),
      createdAt: _parseDateTime(json['created_at']),
    );
  }

  // Memotong komponen waktu bila tanggal datang dalam format ISO timestamp
  static String _normalizeTanggal(String raw) {
    final trimmed = raw.trim();
    if (trimmed.length >= 10 &&
        RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(trimmed)) {
      return trimmed.substring(0, 10);
    }
    return trimmed;
  }

  // Mengonversi objek relasi PostgREST menjadi Map<String, dynamic> secara aman
  static Map<String, dynamic>? _asJsonMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  // Mengubah model kembali menjadi Map JSON untuk serialisasi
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
      'creator': creator?.toJson(),
      'created_at': createdAt?.toIso8601String(),
    };
  }
}

// Model respons ringkasan dan daftar transaksi arus kas per periode bulan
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

  // Alias kompatibel untuk total pemasukan dan pengeluaran
  double get totalPemasukan => pemasukan;
  double get totalPengeluaran => pengeluaran;

  // Memverifikasi konsistensi perhitungan keuntungan bersih terhadap pemasukan dan pengeluaran
  bool get keuntunganBersihTepat =>
      (pemasukan - pengeluaran - keuntunganBersih).abs() < 0.005;

  // Mengurai respons ringkasan arus kas serta menghitung total otomatis bila ringkasan tidak tersedia
  factory ArusKasResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : <String, dynamic>{};
    final ringkasan = data['ringkasan'] is Map
        ? Map<String, dynamic>.from(data['ringkasan'] as Map)
        : <String, dynamic>{};
    final rawItems = data['transaksi'] is List
        ? data['transaksi'] as List
        : <dynamic>[];
    final items = rawItems
        .whereType<Map>()
        .map(
          (e) => TransaksiKeuanganModel.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();

    final computedMasuk = items
        .where((e) => e.jenis == 'pemasukan')
        .fold<double>(0, (sum, e) => sum + e.nominal);
    final computedKeluar = items
        .where((e) => e.jenis == 'pengeluaran')
        .fold<double>(0, (sum, e) => sum + e.nominal);

    final pemasukan = ringkasan['total_pemasukan'] != null
        ? FormatHelper.toDoubleSafe(ringkasan['total_pemasukan'])
        : computedMasuk;
    final pengeluaran = ringkasan['total_pengeluaran'] != null
        ? FormatHelper.toDoubleSafe(ringkasan['total_pengeluaran'])
        : computedKeluar;
    final keuntunganBersih = ringkasan['keuntungan_bersih'] != null
        ? FormatHelper.toDoubleSafe(ringkasan['keuntungan_bersih'])
        : (pemasukan - pengeluaran);

    return ArusKasResponse(
      periode: json['periode']?.toString() ?? '',
      pemasukan: pemasukan,
      pengeluaran: pengeluaran,
      keuntunganBersih: keuntunganBersih,
      items: items,
    );
  }
}

// Model hasil pemanggilan RPC generate_tagihan_sampah di Supabase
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

  // Mengurai hasil jumlah tagihan sampah baru yang diterbitkan
  factory GenerateSampahResult.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : <String, dynamic>{};
    return GenerateSampahResult(
      periode: data['periode']?.toString() ?? json['periode']?.toString() ?? '',
      createdCount: FormatHelper.toIntSafe(data['created_count']),
      skippedCount: FormatHelper.toIntSafe(data['skipped_count']),
      message: json['message']?.toString() ?? '',
    );
  }
}

// Model hasil pembuatan tautan pengingat WhatsApp dan pencatatan waktu reminder_sent_at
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
    final data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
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
