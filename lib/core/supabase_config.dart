import 'package:supabase_flutter/supabase_flutter.dart';

// Konfigurasi terpusat koneksi Supabase dan konstanta penyimpanan berkas Kostara
class SupabaseConfig {
  // Mencegah instansiasi langsung karena seluruh anggota bersifat statis
  const SupabaseConfig._();

  // Alamat proyek Supabase yang disuntikkan melalui --dart-define
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  // Kunci anon/publishable Supabase yang disuntikkan melalui --dart-define
  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  // Penanda apakah konfigurasi Supabase sudah tersedia tanpa memakai .isNotEmpty di ekspresi const
  static const bool isConfigured = url != '' && anonKey != '';

  // Nama bucket publik untuk foto katalog kamar
  static const String unitPublicBucket = 'unit-public';

  // Nama bucket privat untuk dokumen KTP, KK, wajah, bukti bayar, kerusakan, perjanjian, kuitansi, dan PDF RT
  static const String dokumenPrivatBucket = 'dokumen-privat';

  // Mengambil instance klien Supabase yang sudah diinisialisasi
  static SupabaseClient getSupabase() => Supabase.instance.client;

  // Membentuk path penyimpanan privat tepat 2 level folder: {kategori}/{userId}/{namaFileDenganTimestamp}
  static String buildPrivatePath({
    required String kategori,
    required String userId,
    required String namaFile,
  }) {
    // Membersihkan karakter garis miring agar struktur folder tetap tepat 2 level
    final cleanKategori = kategori.trim().replaceAll('/', '');
    final cleanUserId = userId.trim().replaceAll('/', '');
    final rawName = namaFile.trim().split('/').last.split('\\').last;

    // Menyisipkan stempel waktu sebelum ekstensi agar berkas revisi tidak tertimpa cache
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final dotIndex = rawName.lastIndexOf('.');
    final fileNameWithTimestamp = dotIndex > 0
        ? '${rawName.substring(0, dotIndex)}_$timestamp${rawName.substring(dotIndex)}'
        : '${rawName.isEmpty ? 'berkas' : rawName}_$timestamp';

    return '$cleanKategori/$cleanUserId/$fileNameWithTimestamp';
  }
}
