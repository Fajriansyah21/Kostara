import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/format_helper.dart';
import '../core/supabase_config.dart';

// Model data foto kamar yang terhubung ke tabel public.foto_unit dan bucket unit-public
class FotoUnitModel {
  // Primary key BIGSERIAL dari tabel public.foto_unit
  final int id;

  // Foreign key yang merujuk ke unit_kontrakan.id
  final int unitId;

  // Path relatif berkas foto di dalam bucket Supabase unit-public
  final String filePath;

  // URL publik lengkap untuk menampilkan gambar di aplikasi
  final String fileUrl;

  // Keterangan opsional kondisi atau sudut foto kamar
  final String? keterangan;

  FotoUnitModel({
    required this.id,
    required this.unitId,
    required this.filePath,
    required this.fileUrl,
    this.keterangan,
  });

  // Pemetaan baris JSON foto_unit serta pembentukan URL publik dari Supabase Storage
  factory FotoUnitModel.fromJson(Map<String, dynamic> json) {
    final filePath = json['file_path']?.toString() ?? '';
    var fileUrl = json['file_url']?.toString() ?? '';

    // Tabel foto_unit tidak menyimpan kolom file_url sehingga dibentuk dari getPublicUrl
    if (fileUrl.isEmpty && filePath.isNotEmpty) {
      try {
        if (SupabaseConfig.isConfigured) {
          fileUrl = Supabase.instance.client.storage
              .from(SupabaseConfig.unitPublicBucket)
              .getPublicUrl(filePath);
        }
      } catch (_) {
        // Mengabaikan error bila Supabase belum diinisialisasi pada lingkungan pengujian
      }
    }

    return FotoUnitModel(
      id: FormatHelper.toIntSafe(json['id']),
      unitId: FormatHelper.toIntSafe(json['unit_id']),
      filePath: filePath,
      fileUrl: fileUrl,
      keterangan: json['keterangan']?.toString(),
    );
  }

  // Mengubah objek FotoUnitModel menjadi Map JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'unit_id': unitId,
      'file_path': filePath,
      'file_url': fileUrl,
      'keterangan': keterangan,
    };
  }
}

// Model data unit kontrakan yang sesuai dengan tabel public.unit_kontrakan di Supabase
class UnitModel {
  // Primary key BIGSERIAL dari tabel public.unit_kontrakan
  final int id;

  // Kode unik unit misalnya A-01
  final String kodeUnit;

  // Nama lengkap unit kamar atau rumah kontrakan
  final String namaUnit;

  // Nominal harga sewa per bulan
  final double hargaSewa;

  // Daftar fasilitas yang tersedia di unit
  final String fasilitas;

  // Deskripsi tambahan opsional mengenai unit
  final String? deskripsi;

  // Status ketersediaan: kosong, dipesan, terisi, atau perbaikan
  final String status;

  // Daftar foto kondisi kamar terkait
  final List<FotoUnitModel> fotos;

  UnitModel({
    required this.id,
    required this.kodeUnit,
    required this.namaUnit,
    required this.hargaSewa,
    required this.fasilitas,
    this.deskripsi,
    required this.status,
    this.fotos = const [],
  });

  // Pemetaan JSON unit beserta relasi 'foto_unit' (Supabase) atau fallback 'fotos'
  factory UnitModel.fromJson(Map<String, dynamic> json) {
    final rawFotos = json['foto_unit'] ?? json['fotos'];
    final fotosList = rawFotos is List
        ? rawFotos
              .whereType<Map>()
              .map((e) => FotoUnitModel.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : <FotoUnitModel>[];

    return UnitModel(
      id: FormatHelper.toIntSafe(json['id']),
      kodeUnit: json['kode_unit']?.toString() ?? '',
      namaUnit: json['nama_unit']?.toString() ?? '',
      hargaSewa: FormatHelper.toDoubleSafe(json['harga_sewa']),
      fasilitas: json['fasilitas']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString(),
      status: json['status']?.toString() ?? 'kosong',
      fotos: fotosList,
    );
  }

  // Mengubah objek UnitModel menjadi Map JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'kode_unit': kodeUnit,
      'nama_unit': namaUnit,
      'harga_sewa': hargaSewa,
      'fasilitas': fasilitas,
      'deskripsi': deskripsi,
      'status': status,
      'fotos': fotos.map((e) => e.toJson()).toList(),
    };
  }

  // Mengambil URL publik foto pertama sebagai sampul unit tanpa melalui ApiConfig lama
  String? get coverUrl {
    if (fotos.isEmpty) return null;
    final url = fotos.first.fileUrl;
    return url.isEmpty ? null : url;
  }

  // Penanda apakah unit berstatus kosong dan tersedia untuk disewa
  bool get tersedia => status == 'kosong';
}
