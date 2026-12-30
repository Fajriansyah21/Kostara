import '../core/format_helper.dart';

class KomplainModel {
  final int id;
  final int kontrakId;
  final String judul;
  final String deskripsi;
  final String? fotoKerusakanPath;
  final String? fotoKerusakanUrl;
  final String status;
  final String? catatanAdmin;
  final String? kodeUnit;
  final String? namaUnit;
  final String? namaPenyewa;
  final String? createdAt;
  final String? updatedAt;

  const KomplainModel({
    required this.id,
    required this.kontrakId,
    required this.judul,
    required this.deskripsi,
    this.fotoKerusakanPath,
    this.fotoKerusakanUrl,
    required this.status,
    this.catatanAdmin,
    this.kodeUnit,
    this.namaUnit,
    this.namaPenyewa,
    this.createdAt,
    this.updatedAt,
  });

  bool get bisaDiproses => status == 'menunggu';

  bool get bisaDiselesaikan => status == 'diproses';

  String? get nextStatus => switch (status) {
        'menunggu' => 'diproses',
        'diproses' => 'selesai',
        _ => null,
      };

  factory KomplainModel.fromJson(Map<String, dynamic> json) {
    final kontrak = _asMap(json['kontrak']);
    final unit = _asMap(kontrak?['unit']);
    final user = _asMap(kontrak?['user']);
    final fotoPath = _nullableString(json['foto_kerusakan_path']);
    final providedUrl = _nullableString(json['foto_kerusakan_url']);

    return KomplainModel(
      id: FormatHelper.toIntSafe(json['id']),
      kontrakId: FormatHelper.toIntSafe(json['kontrak_id']),
      judul: json['judul']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString() ?? '',
      fotoKerusakanPath: fotoPath,
      fotoKerusakanUrl: providedUrl ?? _privatePhotoUrl(fotoPath),
      status: json['status']?.toString() ?? '',
      catatanAdmin: _nullableString(json['catatan_admin']),
      kodeUnit: _nullableString(unit?['kode_unit']),
      namaUnit: _nullableString(unit?['nama_unit']),
      namaPenyewa: _nullableString(user?['nama_lengkap']),
      createdAt: _nullableString(json['created_at']),
      updatedAt: _nullableString(json['updated_at']),
    );
  }

  static Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  static String? _nullableString(dynamic value) {
    if (value == null) return null;
    final text = value.toString();
    return text.isEmpty ? null : text;
  }

  static String? _privatePhotoUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    final normalized = path.replaceAll('\\', '/');
    final filename = normalized.split('/').last;
    if (filename.isEmpty) return null;
    return '/api/files/private/kerusakan/$filename';
  }
}
