import '../core/format_helper.dart';
import '../models/user_model.dart';

// Model data verifikasi identitas penyewa sesuai tabel public.verifikasi_penyewa
class VerifikasiModel {
  final int id;
  final String userId;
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

  // Mengurai respons Supabase/PostgREST menjadi VerifikasiModel (user_id berupa UUID String)
  factory VerifikasiModel.fromJson(Map<String, dynamic> json) {
    final fotoKtpPath = json['foto_ktp_path']?.toString() ?? '';
    final fotoKkPath = json['foto_kk_path']?.toString() ?? '';
    final fotoWajahPath = json['foto_wajah_path']?.toString() ?? '';
    final userMap = _asJsonMap(json['users'] ?? json['user']);

    return VerifikasiModel(
      id: FormatHelper.toIntSafe(json['id']),
      userId: json['user_id']?.toString() ?? '',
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
      user: userMap != null ? UserModel.fromJson(userMap) : null,
    );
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

  // Mengembalikan path bucket dokumen-privat (atau raw jika tersedia) tanpa URL Laravel lama
  String? _resolvePath(String? raw, String path) {
    if (raw != null && raw.trim().isNotEmpty) return raw.trim();
    if (path.trim().isNotEmpty) return path.trim();
    return null;
  }

  String? get fotoKtpUrl => _resolvePath(fotoKtpUrlRaw, fotoKtpPath);
  String? get fotoKkUrl => _resolvePath(fotoKkUrlRaw, fotoKkPath);
  String? get fotoWajahUrl => _resolvePath(fotoWajahUrlRaw, fotoWajahPath);

  bool get isMenunggu => statusVerifikasi == 'menunggu';

  // Mengubah model kembali menjadi Map JSON untuk serialisasi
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
