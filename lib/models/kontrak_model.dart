import '../core/format_helper.dart';
import 'tagihan_model.dart';
import 'unit_model.dart';
import 'user_model.dart';
import 'verifikasi_model.dart';

// Model data kontrak sewa sesuai tabel public.kontrak_sewa di Supabase
class KontrakModel {
  final int id;
  final String userId;
  final int unitId;
  final String tanggalMulai;
  final String tanggalSelesai;
  final double hargaKesepakatan;
  final String skemaBayar;
  final String? dokumenPerjanjianPath;
  final String? pdfRtPath;
  final String? perjanjianUrlRaw;
  final String? pdfRtUrlRaw;
  final String statusKontrak;
  final UserModel? user;
  final VerifikasiModel? verifikasi;
  final UnitModel? unit;
  final List<TagihanModel> tagihan;

  const KontrakModel({
    required this.id,
    required this.userId,
    required this.unitId,
    required this.tanggalMulai,
    required this.tanggalSelesai,
    required this.hargaKesepakatan,
    required this.skemaBayar,
    this.dokumenPerjanjianPath,
    this.pdfRtPath,
    this.perjanjianUrlRaw,
    this.pdfRtUrlRaw,
    required this.statusKontrak,
    this.user,
    this.verifikasi,
    this.unit,
    this.tagihan = const [],
  });

  // Mengurai respons Supabase/PostgREST dengan fallback relasi lama dan parsing defensif verifikasi
  factory KontrakModel.fromJson(Map<String, dynamic> json) {
    final userJson = _asJsonMap(json['users'] ?? json['user']);
    // Relasi users.verifikasi_penyewa dari PostgREST bisa berupa Map atau List berisi 1 elemen
    final verifikasiJson = _extractSingleMap(
      userJson?['verifikasi_penyewa'] ?? userJson?['verifikasi'],
    );
    final unitJson = _asJsonMap(json['unit_kontrakan'] ?? json['unit']);
    final rawTagihan = json['tagihan'] as List<dynamic>? ?? const [];

    return KontrakModel(
      id: FormatHelper.toIntSafe(json['id']),
      userId: json['user_id']?.toString() ?? '',
      unitId: FormatHelper.toIntSafe(json['unit_id']),
      tanggalMulai: json['tanggal_mulai']?.toString() ?? '',
      tanggalSelesai: json['tanggal_selesai']?.toString() ?? '',
      hargaKesepakatan: FormatHelper.toDoubleSafe(json['harga_kesepakatan']),
      skemaBayar: json['skema_bayar']?.toString() ?? '',
      dokumenPerjanjianPath: json['dokumen_perjanjian_path']?.toString(),
      pdfRtPath: json['pdf_rt_path']?.toString(),
      perjanjianUrlRaw: json['perjanjian_url']?.toString(),
      pdfRtUrlRaw: json['pdf_rt_url']?.toString(),
      statusKontrak: json['status_kontrak']?.toString() ?? '',
      user: userJson == null ? null : UserModel.fromJson(userJson),
      verifikasi: verifikasiJson == null
          ? null
          : VerifikasiModel.fromJson(verifikasiJson),
      unit: unitJson == null ? null : UnitModel.fromJson(unitJson),
      tagihan: rawTagihan
          .whereType<Map>()
          .map((item) => TagihanModel.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
    );
  }

  // Mengonversi nilai dinamis menjadi Map<String, dynamic>
  static Map<String, dynamic>? _asJsonMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  // Mengambil satu Map baik dari objek langsung maupun elemen pertama List hasil join PostgREST
  static Map<String, dynamic>? _extractSingleMap(dynamic value) {
    if (value is List) {
      if (value.isEmpty) return null;
      return _asJsonMap(value.first);
    }
    return _asJsonMap(value);
  }

  // Mengembalikan path dokumen perjanjian di bucket dokumen-privat
  String? get perjanjianUrl {
    if (perjanjianUrlRaw != null && perjanjianUrlRaw!.trim().isNotEmpty) {
      return perjanjianUrlRaw!.trim();
    }
    if (dokumenPerjanjianPath == null ||
        dokumenPerjanjianPath!.trim().isEmpty) {
      return null;
    }
    return dokumenPerjanjianPath!.trim();
  }

  // Mengembalikan path bundel PDF Pak RT di bucket dokumen-privat
  String? get pdfRtUrl {
    if (pdfRtUrlRaw != null && pdfRtUrlRaw!.trim().isNotEmpty) {
      return pdfRtUrlRaw!.trim();
    }
    if (pdfRtPath == null || pdfRtPath!.trim().isEmpty) return null;
    return pdfRtPath!.trim();
  }
}
