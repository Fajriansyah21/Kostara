import '../core/format_helper.dart';

// Model laporan kerusakan/komplain sesuai tabel public.laporan_kerusakan di Supabase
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

  // Menentukan langkah status berurutan berikutnya sesuai aturan trigger database
  String? get nextStatus => switch (status) {
        'menunggu' => 'diproses',
        'diproses' => 'selesai',
        _ => null,
      };

  // Mengurai respons Supabase/PostgREST dengan dukungan fallback key relasi lama
  factory KomplainModel.fromJson(Map<String, dynamic> json) {
    final kontrak = _asMap(json['kontrak_sewa'] ?? json['kontrak']);
    final unit = _asMap(kontrak?['unit_kontrakan'] ?? kontrak?['unit']);
    final user = _asMap(kontrak?['users'] ?? kontrak?['user']);
    final fotoPath = _nullableString(json['foto_kerusakan_path']);
    final providedUrl = _nullableString(json['foto_kerusakan_url']);

    return KomplainModel(
      id: FormatHelper.toIntSafe(json['id']),
      kontrakId: FormatHelper.toIntSafe(json['kontrak_id']),
      judul: json['judul']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString() ?? '',
      // Menyimpan path bucket dokumen-privat apa adanya tanpa prefix URL Laravel
      fotoKerusakanPath: fotoPath,
      fotoKerusakanUrl: providedUrl ?? fotoPath,
      status: json['status']?.toString() ?? '',
      catatanAdmin: _nullableString(json['catatan_admin']),
      kodeUnit: _nullableString(unit?['kode_unit']),
      namaUnit: _nullableString(unit?['nama_unit']),
      namaPenyewa: _nullableString(user?['nama_lengkap']),
      createdAt: _nullableString(json['created_at']),
      updatedAt: _nullableString(json['updated_at']),
    );
  }

  // Mengonversi objek relasi PostgREST menjadi Map<String, dynamic> secara aman
  static Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  static String? _nullableString(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }
}
