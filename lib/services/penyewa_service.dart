import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';
import '../models/komplain_model.dart';
import '../models/kontrak_model.dart';
import '../models/pengumuman_model.dart';
import '../models/tagihan_model.dart';
import '../models/unit_model.dart';
import '../models/verifikasi_model.dart';

// Exception bersama untuk menerjemahkan error Supabase menjadi pesan ramah berbahasa Indonesia
class AppServiceException implements Exception {
  final String message;

  const AppServiceException(this.message);

  @override
  String toString() => message;
}

// Service operasi data dan storage privat khusus peran penyewa
class PenyewaService {
  // Batas unggahan gambar privat penyewa sesuai kebijakan bucket dokumen-privat
  static const int maxUploadBytes = 5242880;

  // Kategori gambar yang boleh diunggah langsung oleh penyewa
  static const Set<String> tenantUploadCategories = {
    'ktp',
    'kk',
    'wajah',
    'bukti_bayar',
    'kerusakan',
  };

  SupabaseClient get _supabase => SupabaseConfig.getSupabase();

  // Memastikan sesi autentikasi aktif sebelum query data milik penyewa
  String _requireUserId() {
    final uid = _supabase.auth.currentUser?.id.trim() ?? '';
    if (uid.isEmpty) {
      throw const AppServiceException(
        'Sesi penyewa tidak ditemukan. Silakan masuk kembali.',
      );
    }
    return uid;
  }

  // Mengambil katalog unit beserta foto, default hanya menampilkan unit berstatus kosong
  Future<List<UnitModel>> getKatalogUnits({String? status = 'kosong'}) async {
    try {
      var query = _supabase.from('unit_kontrakan').select('*, foto_unit(*)');
      final cleanStatus = status?.trim();
      if (cleanStatus != null && cleanStatus.isNotEmpty) {
        query = query.eq('status', cleanStatus);
      }
      final rows = await query.order('kode_unit', ascending: true);
      return _mapRows(rows, UnitModel.fromJson);
    } on PostgrestException catch (_) {
      throw const AppServiceException(
        'Katalog unit belum dapat dimuat. Silakan coba lagi.',
      );
    }
  }

  // Mengambil satu baris verifikasi milik penyewa yang sedang login
  Future<VerifikasiModel?> getVerifikasiSaya() async {
    final uid = _requireUserId();
    try {
      final row = await _supabase
          .from('verifikasi_penyewa')
          .select('*, users(id, nama_lengkap, email, no_hp, role)')
          .eq('user_id', uid)
          .maybeSingle();
      return row == null ? null : VerifikasiModel.fromJson(_asJsonMap(row));
    } on PostgrestException catch (_) {
      throw const AppServiceException(
        'Data verifikasi belum dapat dimuat. Silakan coba lagi.',
      );
    }
  }

  // Mengirim verifikasi baru atau revisi dengan dokumen KTP, KK, dan wajah
  Future<VerifikasiModel> submitVerifikasi({
    required String nik,
    required String pekerjaan,
    required String noWaDarurat,
    Uint8List? ktpBytes,
    String? ktpFilename,
    Uint8List? kkBytes,
    String? kkFilename,
    Uint8List? wajahBytes,
    String? wajahFilename,
    VerifikasiModel? existing,
  }) async {
    final uid = _requireUserId();
    final cleanNik = nik.trim();
    if (!RegExp(r'^\d{16}$').hasMatch(cleanNik)) {
      throw const AppServiceException('NIK harus terdiri dari 16 digit angka.');
    }

    final status = existing?.statusVerifikasi.trim() ?? '';
    if (existing != null && existing.userId != uid) {
      throw const AppServiceException('Data verifikasi bukan milik akun ini.');
    }
    if (existing != null && status == 'menunggu') {
      throw const AppServiceException(
        'Data verifikasi sudah terkirim dan sedang menunggu pemeriksaan.',
      );
    }
    if (existing != null && status == 'disetujui') {
      throw const AppServiceException(
        'Data verifikasi sudah disetujui dan tidak perlu dikirim ulang.',
      );
    }
    if (existing != null && status != 'belum_lengkap' && status != 'ditolak') {
      throw const AppServiceException(
        'Status verifikasi tidak valid untuk revisi.',
      );
    }

    // Melarang pemakaian path verifikasi lama yang tidak berada di folder sesi aktif
    if (existing != null &&
        [
          existing.fotoKtpPath,
          existing.fotoKkPath,
          existing.fotoWajahPath,
        ].any((path) => path.isNotEmpty && !_belongsToUserPath(path, uid))) {
      throw const AppServiceException('Path dokumen verifikasi tidak valid.');
    }

    final uploadedPaths = <String>[];
    try {
      final ktpPath = await _resolveVerificationFile(
        kategori: 'ktp',
        uid: uid,
        bytes: ktpBytes,
        filename: ktpFilename,
        oldPath: existing?.fotoKtpPath,
        required: existing == null,
        label: 'KTP',
        uploadedPaths: uploadedPaths,
      );
      final kkPath = await _resolveVerificationFile(
        kategori: 'kk',
        uid: uid,
        bytes: kkBytes,
        filename: kkFilename,
        oldPath: existing?.fotoKkPath,
        required: existing == null,
        label: 'KK',
        uploadedPaths: uploadedPaths,
      );
      final wajahPath = await _resolveVerificationFile(
        kategori: 'wajah',
        uid: uid,
        bytes: wajahBytes,
        filename: wajahFilename,
        oldPath: existing?.fotoWajahPath,
        required: existing == null,
        label: 'wajah',
        uploadedPaths: uploadedPaths,
      );

      final payload = <String, dynamic>{
        'nik': cleanNik,
        'pekerjaan': pekerjaan.trim(),
        'no_wa_darurat': noWaDarurat.trim(),
        'foto_ktp_path': ktpPath,
        'foto_kk_path': kkPath,
        'foto_wajah_path': wajahPath,
        'status_verifikasi': 'menunggu',
        'verified_at': null,
        'catatan_revisi': null,
      };

      final row = existing == null
          ? await _supabase
                .from('verifikasi_penyewa')
                .insert({'user_id': uid, ...payload})
                .select('*, users(id, nama_lengkap, email, no_hp, role)')
                .single()
          : await _supabase
                .from('verifikasi_penyewa')
                .update(payload)
                .eq('user_id', uid)
                .select('*, users(id, nama_lengkap, email, no_hp, role)')
                .single();
      return VerifikasiModel.fromJson(_asJsonMap(row));
    } on PostgrestException catch (_) {
      await _removeUploadedFiles(uploadedPaths);
      throw const AppServiceException(
        'Data verifikasi belum berhasil dikirim. Silakan coba lagi.',
      );
    } on AppServiceException {
      await _removeUploadedFiles(uploadedPaths);
      rethrow;
    }
  }

  // Mengambil seluruh kontrak milik penyewa beserta profil dan detail unit
  Future<List<KontrakModel>> getKontrakSaya() async {
    final uid = _requireUserId();
    try {
      final rows = await _supabase
          .from('kontrak_sewa')
          .select(
            '*, users(id, nama_lengkap, email, no_hp, role, verifikasi_penyewa(*)), unit_kontrakan(*, foto_unit(*))',
          )
          .eq('user_id', uid)
          .order('created_at', ascending: false);
      return _mapRows(rows, KontrakModel.fromJson);
    } on PostgrestException catch (_) {
      throw const AppServiceException(
        'Data kontrak belum dapat dimuat. Silakan coba lagi.',
      );
    }
  }

  // Mengajukan kontrak sewa melalui RPC Supabase ajukan_kontrak
  Future<void> ajukanKontrak({
    required int unitId,
    required DateTime tanggalMulai,
    required int durasiBulan,
    required String skemaBayar,
    int jumlahCicilan = 2,
  }) async {
    _requireUserId();
    try {
      await _supabase.rpc(
        'ajukan_kontrak',
        params: {
          'p_unit_id': unitId,
          'p_tanggal_mulai': _formatDate(tanggalMulai),
          'p_durasi_bulan': durasiBulan,
          'p_skema_bayar': skemaBayar.trim(),
          'p_jumlah_cicilan': jumlahCicilan,
        },
      );
    } on PostgrestException catch (e) {
      throw AppServiceException(_friendlyPostgrestMessage(e));
    }
  }

  // Mengambil tagihan milik kontrak penyewa beserta riwayat pembayaran
  Future<List<TagihanModel>> getTagihanSaya({List<int>? kontrakIds}) async {
    final uid = _requireUserId();
    try {
      // Mengambil ID kontrak milik sesi aktif agar filter opsional tidak membuka tagihan akun lain
      final ownedIds =
          (await _supabase.from('kontrak_sewa').select('id').eq('user_id', uid))
              .whereType<Map>()
              .map((row) => int.tryParse(row['id']?.toString() ?? '') ?? 0)
              .where((id) => id > 0)
              .toSet();
      final ids = kontrakIds == null
          ? ownedIds.toList()
          : kontrakIds.where(ownedIds.contains).toList();
      if (ids.isEmpty) return [];

      final rows = await _supabase
          .from('tagihan')
          .select(
            '*, pembayaran(*), kontrak_sewa(id, user_id, unit_id, users(id, nama_lengkap, no_hp), unit_kontrakan(id, kode_unit, nama_unit))',
          )
          .inFilter('kontrak_id', ids)
          .order('jatuh_tempo', ascending: true);
      return _mapRows(rows, TagihanModel.fromJson);
    } on PostgrestException catch (_) {
      throw const AppServiceException(
        'Data tagihan belum dapat dimuat. Silakan coba lagi.',
      );
    }
  }

  // Mengirim pembayaran tagihan dan bukti transfer bila metode transfer dipilih
  Future<void> kirimPembayaran({
    required int tagihanId,
    required String metodeBayar,
    required double nominalBayar,
    Uint8List? buktiBytes,
    String? buktiFilename,
  }) async {
    final uid = _requireUserId();
    if (nominalBayar <= 0) {
      throw const AppServiceException(
        'Nominal pembayaran harus lebih dari nol.',
      );
    }

    final cleanMetode = metodeBayar.trim();
    String? buktiPath;
    if (cleanMetode == 'transfer') {
      if (buktiBytes == null || (buktiFilename?.trim().isEmpty ?? true)) {
        throw const AppServiceException(
          'Bukti transfer wajib diunggah untuk pembayaran transfer.',
        );
      }
      buktiPath = await _uploadTenantFile(
        kategori: 'bukti_bayar',
        uid: uid,
        bytes: buktiBytes,
        filename: buktiFilename!,
      );
    }

    try {
      await _supabase.from('pembayaran').insert({
        'tagihan_id': tagihanId,
        'metode_bayar': cleanMetode,
        'nominal_bayar': nominalBayar,
        'bukti_transfer_path': buktiPath,
        'status_konfirmasi': 'menunggu',
      });
    } on PostgrestException catch (_) {
      if (buktiPath != null) await _removeUploadedFiles([buktiPath]);
      throw const AppServiceException(
        'Pembayaran belum berhasil dikirim. Silakan coba lagi.',
      );
    }
  }

  // Mengambil laporan kerusakan milik seluruh kontrak penyewa
  Future<List<KomplainModel>> getKomplainSaya() async {
    final uid = _requireUserId();
    try {
      final kontrakRows = await _supabase
          .from('kontrak_sewa')
          .select('id')
          .eq('user_id', uid);
      final ids = kontrakRows
          .whereType<Map>()
          .map((row) => int.tryParse(row['id']?.toString() ?? '') ?? 0)
          .where((id) => id > 0)
          .toList();
      if (ids.isEmpty) return [];

      final rows = await _supabase
          .from('laporan_kerusakan')
          .select(
            '*, kontrak_sewa(id, user_id, unit_id, users(id, nama_lengkap, no_hp), unit_kontrakan(id, kode_unit, nama_unit))',
          )
          .inFilter('kontrak_id', ids)
          .order('created_at', ascending: false);
      return _mapRows(rows, KomplainModel.fromJson);
    } on PostgrestException catch (_) {
      throw const AppServiceException(
        'Daftar komplain belum dapat dimuat. Silakan coba lagi.',
      );
    }
  }

  // Mengirim laporan kerusakan beserta foto opsional ke kategori kerusakan
  Future<void> kirimKomplain({
    required int kontrakId,
    required String judul,
    required String deskripsi,
    Uint8List? fotoBytes,
    String? fotoFilename,
  }) async {
    final uid = _requireUserId();
    String? fotoPath;
    // Memastikan foto komplain memiliki bytes dan nama file yang berpasangan
    if (fotoBytes != null && (fotoFilename?.trim().isEmpty ?? true)) {
      throw const AppServiceException('Nama file foto kerusakan wajib diisi.');
    }
    if (fotoBytes != null && (fotoFilename?.trim().isNotEmpty ?? false)) {
      fotoPath = await _uploadTenantFile(
        kategori: 'kerusakan',
        uid: uid,
        bytes: fotoBytes,
        filename: fotoFilename!,
      );
    }

    try {
      await _supabase.from('laporan_kerusakan').insert({
        'kontrak_id': kontrakId,
        'judul': judul.trim(),
        'deskripsi': deskripsi.trim(),
        'foto_kerusakan_path': fotoPath,
        'status': 'menunggu',
      });
    } on PostgrestException catch (_) {
      if (fotoPath != null) await _removeUploadedFiles([fotoPath]);
      throw const AppServiceException(
        'Laporan kerusakan belum berhasil dikirim. Silakan coba lagi.',
      );
    }
  }

  // Mengambil seluruh pengumuman beserta profil pembuatnya
  Future<List<PengumumanModel>> getPengumuman() async {
    // Memastikan daftar pengumuman hanya dimuat dalam sesi penyewa aktif
    _requireUserId();
    try {
      final rows = await _supabase
          .from('pengumuman')
          .select(
            '*, creator:users!created_by(id, nama_lengkap, email, no_hp, role)',
          )
          .order('created_at', ascending: false);
      return _mapRows(rows, PengumumanModel.fromJson);
    } on PostgrestException catch (_) {
      throw const AppServiceException(
        'Daftar pengumuman belum dapat dimuat. Silakan coba lagi.',
      );
    }
  }

  // Memperbarui profil penyewa tanpa pernah mengubah kolom role
  Future<void> updateProfil({
    required String namaLengkap,
    required String noHp,
  }) async {
    // Memvalidasi sesi sebelum menyimpan nama dan nomor WhatsApp tanpa kolom role
    final uid = _requireUserId();
    try {
      await _supabase
          .from('users')
          .update({'nama_lengkap': namaLengkap.trim(), 'no_hp': noHp.trim()})
          .eq('id', uid);
    } on PostgrestException catch (_) {
      throw const AppServiceException(
        'Profil belum berhasil diperbarui. Silakan coba lagi.',
      );
    }
  }

  // Mengunduh berkas privat milik penyewa dari bucket dokumen-privat
  Future<Uint8List> downloadPrivateBytes(String path) async {
    final cleanPath = _normalizePrivatePath(path);
    if (!_canReadPrivatePath(cleanPath)) {
      throw const AppServiceException(
        'Berkas ini tidak dapat diakses penyewa.',
      );
    }
    try {
      return await _supabase.storage
          .from(SupabaseConfig.dokumenPrivatBucket)
          .download(cleanPath);
    } on StorageException catch (_) {
      throw const AppServiceException(
        'Berkas privat gagal dimuat. Pastikan berkas masih tersedia.',
      );
    }
  }

  // Membuat tautan sementara untuk berkas privat yang boleh dibaca penyewa
  Future<String> createPrivateSignedUrl(
    String path, {
    int expiresIn = 300,
  }) async {
    final cleanPath = _normalizePrivatePath(path);
    if (!_canReadPrivatePath(cleanPath)) {
      throw const AppServiceException(
        'Berkas ini tidak dapat diakses penyewa.',
      );
    }
    try {
      return await _supabase.storage
          .from(SupabaseConfig.dokumenPrivatBucket)
          .createSignedUrl(cleanPath, expiresIn);
    } on StorageException catch (_) {
      throw const AppServiceException(
        'Tautan berkas sementara belum dapat dibuat.',
      );
    }
  }

  // Memvalidasi dan mengunggah gambar privat dengan struktur folder dua level
  Future<String> _uploadTenantFile({
    required String kategori,
    required String uid,
    required Uint8List bytes,
    required String filename,
  }) async {
    if (!tenantUploadCategories.contains(kategori)) {
      throw const AppServiceException(
        'Kategori berkas tidak diizinkan untuk penyewa.',
      );
    }
    if (bytes.isEmpty) {
      throw const AppServiceException(
        'Berkas kosong dan tidak dapat diunggah.',
      );
    }
    if (bytes.length > maxUploadBytes) {
      throw const AppServiceException(
        'Ukuran berkas melebihi batas maksimal 5 MB.',
      );
    }

    final contentType = _resolveTenantImageContentType(filename);
    final cleanName = _sanitizeFileName(filename);
    // Membentuk path tepat dua level dengan timestamp di depan nama file
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final storagePath = '$kategori/$uid/${timestamp}_$cleanName';

    try {
      await _supabase.storage
          .from(SupabaseConfig.dokumenPrivatBucket)
          .uploadBinary(
            storagePath,
            bytes,
            fileOptions: FileOptions(contentType: contentType, upsert: false),
          );
      return storagePath;
    } on StorageException catch (_) {
      throw const AppServiceException(
        'Berkas belum berhasil diunggah ke penyimpanan privat.',
      );
    }
  }

  // Memakai file lama atau mengunggah file baru untuk satu dokumen verifikasi
  Future<String> _resolveVerificationFile({
    required String kategori,
    required String uid,
    required Uint8List? bytes,
    required String? filename,
    required String? oldPath,
    required bool required,
    required String label,
    required List<String> uploadedPaths,
  }) async {
    // Menolak pasangan byte dan nama file yang tidak lengkap agar revisi tidak diam-diam memakai file lama
    if (bytes != null && (filename?.trim().isEmpty ?? true)) {
      throw AppServiceException('Nama file foto $label wajib diisi.');
    }
    if (bytes != null && (filename?.trim().isNotEmpty ?? false)) {
      final path = await _uploadTenantFile(
        kategori: kategori,
        uid: uid,
        bytes: bytes,
        filename: filename!,
      );
      uploadedPaths.add(path);
      return path;
    }
    final existingPath = oldPath?.trim() ?? '';
    if (!required && existingPath.isNotEmpty) return existingPath;
    throw AppServiceException('Foto $label wajib diunggah.');
  }

  // Menghapus file yang baru terunggah bila penyimpanan data gagal
  Future<void> _removeUploadedFiles(List<String> paths) async {
    if (paths.isEmpty) return;
    try {
      await _supabase.storage
          .from(SupabaseConfig.dokumenPrivatBucket)
          .remove(paths);
    } catch (_) {}
  }

  // Menentukan MIME gambar yang diizinkan berdasarkan ekstensi file
  String _resolveTenantImageContentType(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        throw const AppServiceException(
          'Tipe berkas harus JPG, JPEG, PNG, atau WEBP.',
        );
    }
  }

  // Menyediakan normalisasi nama berkas yang dapat diuji tanpa koneksi Supabase
  @visibleForTesting
  static String sanitizeUploadFileName(String rawFilename) {
    final baseName = rawFilename.trim().split(RegExp(r'[\\/]')).last;
    final cleaned = baseName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return cleaned.isEmpty ? 'berkas.jpg' : cleaned;
  }

  // Membersihkan nama file agar aman dipakai sebagai bagian path storage
  String _sanitizeFileName(String rawFilename) =>
      sanitizeUploadFileName(rawFilename);

  // Membersihkan path dan menolak kategori pdf_rt untuk akses penyewa
  String _normalizePrivatePath(String rawPath) {
    var cleaned = rawPath.trim();
    while (cleaned.startsWith('/')) {
      cleaned = cleaned.substring(1);
    }
    return cleaned;
  }

  // Memastikan kategori, struktur dua level folder, dan UID path sesuai sesi aktif
  bool _belongsToUserPath(String path, String uid) {
    const allowed = {
      'ktp',
      'kk',
      'wajah',
      'bukti_bayar',
      'kerusakan',
      'perjanjian',
      'kuitansi',
    };
    final parts = path.split('/');
    return parts.length == 3 &&
        allowed.contains(parts[0]) &&
        parts[1] == uid &&
        parts[2].isNotEmpty;
  }

  // Memastikan path privat tidak kosong dan hanya mengarah ke berkas milik penyewa
  bool _canReadPrivatePath(String path) {
    final uid = _supabase.auth.currentUser?.id.trim() ?? '';
    return uid.isNotEmpty && _belongsToUserPath(path, uid);
  }

  // Mengubah tanggal menjadi format YYYY-MM-DD yang dibutuhkan RPC
  String _formatDate(DateTime value) {
    final local = value.toLocal();
    return '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}';
  }

  String _friendlyPostgrestMessage(PostgrestException error) {
    final message = error.message.trim();
    return message.isEmpty
        ? 'Permintaan belum berhasil diproses. Silakan coba lagi.'
        : message;
  }

  Map<String, dynamic> _asJsonMap(Map row) => Map<String, dynamic>.from(row);

  List<T> _mapRows<T>(
    List<dynamic> rows,
    T Function(Map<String, dynamic>) mapper,
  ) => rows.whereType<Map>().map((row) => mapper(_asJsonMap(row))).toList();
}
