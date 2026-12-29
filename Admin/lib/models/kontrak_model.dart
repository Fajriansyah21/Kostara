import '../core/format_helper.dart';
import 'tagihan_model.dart';
import 'unit_model.dart';
import 'user_model.dart';
import 'verifikasi_model.dart';

class KontrakModel {
  final int id;
  final int userId;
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

  factory KontrakModel.fromJson(Map<String, dynamic> json) {
    final userJson = _asJsonMap(json['user']);
    final verifikasiJson = _asJsonMap(userJson?['verifikasi']);
    final unitJson = _asJsonMap(json['unit']);
    final rawTagihan = json['tagihan'] as List<dynamic>? ?? const [];

    return KontrakModel(
      id: FormatHelper.toIntSafe(json['id']),
      userId: FormatHelper.toIntSafe(json['user_id']),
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
          .map((item) => TagihanModel.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  static Map<String, dynamic>? _asJsonMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  static String _fileName(String path) => path.split('/').last;

  String? get perjanjianUrl {
    if (perjanjianUrlRaw != null && perjanjianUrlRaw!.isNotEmpty) {
      return perjanjianUrlRaw;
    }
    if (dokumenPerjanjianPath == null || dokumenPerjanjianPath!.isEmpty) {
      return null;
    }
    return '/api/files/private/perjanjian/${_fileName(dokumenPerjanjianPath!)}';
  }

  String? get pdfRtUrl {
    if (pdfRtUrlRaw != null && pdfRtUrlRaw!.isNotEmpty) return pdfRtUrlRaw;
    if (pdfRtPath == null || pdfRtPath!.isEmpty) return null;
    return '/api/files/private/pdf_rt/${_fileName(pdfRtPath!)}';
  }
}
