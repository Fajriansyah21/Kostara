import '../core/format_helper.dart';
import '../models/user_model.dart';

class VerifikasiModel {
  final int id;
  final int userId;
  final String nik;
  final String pekerjaan;
  final String noWaDarurat;
  final String fotoKtpPath;
  final String fotoKkPath;
  final String fotoWajahPath;
  final String? fotoKtpUrlRaw;
  final String? fotoKkUrlRaw;
  final String? fotoWajahUrlRaw;
  final String statusVerifikasi;
  final String? catatanRevisi;
  final DateTime? verifiedAt;
  final DateTime? createdAt;
  final UserModel? user;

  const VerifikasiModel({
    required this.id,
    required this.userId,
    required this.nik,
    required this.pekerjaan,
    required this.noWaDarurat,
    required this.fotoKtpPath,
    required this.fotoKkPath,
    required this.fotoWajahPath,
    this.fotoKtpUrlRaw,
    this.fotoKkUrlRaw,
    this.fotoWajahUrlRaw,
    required this.statusVerifikasi,
    this.catatanRevisi,
    this.verifiedAt,
    this.createdAt,
    this.user,
  });

  factory VerifikasiModel.fromJson(Map<String, dynamic> json) {
    final fotoKtpPath = json['foto_ktp_path']?.toString() ?? '';
    final fotoKkPath = json['foto_kk_path']?.toString() ?? '';
    final fotoWajahPath = json['foto_wajah_path']?.toString() ?? '';

    return VerifikasiModel(
      id: FormatHelper.toIntSafe(json['id']),
      userId: FormatHelper.toIntSafe(json['user_id']),
      nik: json['nik']?.toString() ?? '',
      pekerjaan: json['pekerjaan']?.toString() ?? '',
      noWaDarurat: json['no_wa_darurat']?.toString() ?? '',
      fotoKtpPath: fotoKtpPath,
      fotoKkPath: fotoKkPath,
      fotoWajahPath: fotoWajahPath,
      fotoKtpUrlRaw: json['foto_ktp_url']?.toString(),
      fotoKkUrlRaw: json['foto_kk_url']?.toString(),
      fotoWajahUrlRaw: json['foto_wajah_url']?.toString(),
      statusVerifikasi: json['status_verifikasi']?.toString() ?? '',
      catatanRevisi: json['catatan_revisi']?.toString(),
      verifiedAt: _parseDateTime(json['verified_at']),
      createdAt: _parseDateTime(json['created_at']),
      user: json['user'] != null
          ? UserModel.fromJson(json['user'] as Map<String, dynamic>)
          : null,
    );
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  static String _fileName(String path) {
    return path.split('/').last;
  }

  String? _resolveUrl(String? raw, String path, String folder) {
    if (raw != null && raw.isNotEmpty) return raw;
    if (path.isNotEmpty) return '/api/files/private/$folder/${_fileName(path)}';
    return null;
  }

  String? get fotoKtpUrl =>
      _resolveUrl(fotoKtpUrlRaw, fotoKtpPath, 'ktp');
  String? get fotoKkUrl => _resolveUrl(fotoKkUrlRaw, fotoKkPath, 'kk');
  String? get fotoWajahUrl =>
      _resolveUrl(fotoWajahUrlRaw, fotoWajahPath, 'wajah');

  bool get isMenunggu => statusVerifikasi == 'menunggu';

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'nik': nik,
      'pekerjaan': pekerjaan,
      'no_wa_darurat': noWaDarurat,
      'foto_ktp_path': fotoKtpPath,
      'foto_kk_path': fotoKkPath,
      'foto_wajah_path': fotoWajahPath,
      'foto_ktp_url': fotoKtpUrlRaw,
      'foto_kk_url': fotoKkUrlRaw,
      'foto_wajah_url': fotoWajahUrlRaw,
      'status_verifikasi': statusVerifikasi,
      'catatan_revisi': catatanRevisi,
      'verified_at': verifiedAt?.toIso8601String(),
      'created_at': createdAt?.toIso8601String(),
      'user': user?.toJson(),
    };
  }
}
