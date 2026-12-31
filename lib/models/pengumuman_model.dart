import '../core/format_helper.dart';

// Model data pengumuman sesuai tabel public.pengumuman di Supabase
class PengumumanModel {
  final int id;
  final String judul;
  final String isi;
  final String? createdBy;
  final String? creatorName;
  final String? createdAt;
  final String? updatedAt;

  const PengumumanModel({
    required this.id,
    required this.judul,
    required this.isi,
    this.createdBy,
    this.creatorName,
    this.createdAt,
    this.updatedAt,
  });

  // Mengurai respons Supabase/PostgREST dengan created_by UUID String dan fallback relasi 'users'
  factory PengumumanModel.fromJson(Map<String, dynamic> json) {
    final creator = _asMap(json['creator'] ?? json['users']);
    final rawCreatedBy = json['created_by'];

    return PengumumanModel(
      id: FormatHelper.toIntSafe(json['id']),
      judul: json['judul']?.toString() ?? '',
      isi: json['isi']?.toString() ?? '',
      createdBy: rawCreatedBy?.toString().trim().isEmpty == true
          ? null
          : rawCreatedBy?.toString(),
      creatorName: creator?['nama_lengkap']?.toString(),
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }

  // Mengonversi objek relasi PostgREST menjadi Map<String, dynamic> secara aman
  static Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }
}
