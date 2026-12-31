import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/format_helper.dart';
import '../core/supabase_config.dart';
import '../models/komplain_model.dart';
import '../models/pengumuman_model.dart';
import '../models/tagihan_model.dart';
import '../models/transaksi_keuangan_model.dart';

typedef JsonMap = Map<String, dynamic>;

class AdminService {

  // Mengambil instance klien Supabase untuk operasi database dan storage
  SupabaseClient get _supabase => SupabaseConfig.getSupabase();

  // Mengambil ringkasan dashboard admin langsung dari Supabase secara paralel
  Future<JsonMap> getDashboard({String? bulan}) async {
    // Menentukan periode bulan (format YYYY-MM) dan memakai bulan berjalan sebagai cadangan
    final periode = _resolvePeriodeDashboard(bulan);

    // Menghitung rentang tanggal awal dan akhir bulan secara aman termasuk pergantian tahun
    final rentang = _hitungRentangTanggalBulan(periode);
    final startDate = rentang.startDate;
    final endDate = rentang.endDate;

    try {
      // Menjalankan seluruh query ringkasan secara paralel agar waktu muat lebih singkat
      final results = await Future.wait<dynamic>([
        _supabase.from('unit_kontrakan').select('status'),
        _supabase
            .from('kontrak_sewa')
            .select('id')
            .eq('status_kontrak', 'menunggak'),
        _supabase
            .from('transaksi_keuangan')
            .select('jenis, nominal')
            .gte('tanggal', startDate)
            .lt('tanggal', endDate),
        _supabase.from('laporan_kerusakan').select('id').neq('status', 'selesai'),
        _supabase
            .from('pembayaran')
            .select('id')
            .eq('status_konfirmasi', 'menunggu'),
        _supabase
            .from('verifikasi_penyewa')
            .select('id')
            .eq('status_verifikasi', 'menunggu'),
      ]);

      // Menghitung total unit, jumlah unit terisi, dan jumlah unit kosong
      final unitRows = (results[0] as List)
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList();
      final totalUnit = unitRows.length;
      final terisi = unitRows
          .where((row) => row['status']?.toString() == 'terisi')
          .length;
      final kosong = unitRows
          .where((row) => row['status']?.toString() == 'kosong')
          .length;

      // Menghitung jumlah kontrak yang berstatus menunggak
      final menunggak = (results[1] as List).length;

      // Menjumlahkan pemasukan dan pengeluaran bulan terpilih menggunakan konversi angka yang aman
      final transaksiRows = (results[2] as List)
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList();
      double pemasukan = 0.0;
      double pengeluaran = 0.0;
      for (final row in transaksiRows) {
        final jenis = row['jenis']?.toString();
        final nominal = FormatHelper.toDoubleSafe(row['nominal']);
        if (jenis == 'pemasukan') {
          pemasukan += nominal;
        } else if (jenis == 'pengeluaran') {
          pengeluaran += nominal;
        }
      }
      final keuntunganBersih = pemasukan - pengeluaran;

      // Menghitung jumlah laporan kerusakan aktif, pembayaran menunggu, dan verifikasi menunggu
      final komplainAktif = (results[3] as List).length;
      final pembayaranMenunggu = (results[4] as List).length;
      final verifikasiMenunggu = (results[5] as List).length;

      return {
        'periode': periode,
        'data': {
          'ringkasan_unit': {
            'total': totalUnit,
            'terisi': terisi,
            'kosong': kosong,
            'menunggak': menunggak,
          },
          'pemasukan_bulan_ini': pemasukan,
          'pengeluaran_bulan_ini': pengeluaran,
          'keuntungan_bersih': keuntunganBersih,
          'komplain_aktif': komplainAktif,
          'pembayaran_menunggu_konfirmasi': pembayaranMenunggu,
          'verifikasi_menunggu': verifikasiMenunggu,
        },
      };
    } on PostgrestException catch (_) {
      throw Exception(
        'Ringkasan dashboard belum dapat dimuat dari server. Silakan coba lagi.',
      );
    } catch (_) {
      throw Exception(
        'Terjadi kendala saat memuat ringkasan dashboard. Silakan coba lagi.',
      );
    }
  }

  // Memvalidasi format periode YYYY-MM atau mengembalikan periode bulan berjalan
  String _resolvePeriodeDashboard(String? bulan) {
    final trimmed = bulan?.trim() ?? '';
    if (RegExp(r'^\d{4}-\d{2}$').hasMatch(trimmed)) {
      final month = int.tryParse(trimmed.split('-')[1]);
      if (month != null && month >= 1 && month <= 12) {
        return trimmed;
      }
    }
    return FormatHelper.periodeSekarang();
  }

  // Menghitung tanggal awal bulan (inklusif) dan awal bulan berikutnya (eksklusif)
  ({String startDate, String endDate}) _hitungRentangTanggalBulan(
    String periode,
  ) {
    final parts = periode.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final nextYear = month == 12 ? year + 1 : year;
    final nextMonth = month == 12 ? 1 : month + 1;
    final startDate = '$periode-01';
    final endDate = '$nextYear-${nextMonth.toString().padLeft(2, '0')}-01';
    return (startDate: startDate, endDate: endDate);
  }

  // Mengambil daftar unit kontrakan beserta relasi foto_unit dari Supabase
  Future<JsonMap> getUnits({String? status}) async {
    var query = _supabase.from('unit_kontrakan').select('*, foto_unit(*)');
    if (status != null && status.isNotEmpty) {
      query = query.eq('status', status);
    }

    // Mengurutkan unit berdasarkan kode_unit secara menaik
    final rows = await query.order('kode_unit', ascending: true);
    return {'data': List<Map<String, dynamic>>.from(rows)};
  }

  // Mengambil detail satu unit beserta relasi foto_unit berdasarkan ID
  Future<JsonMap> getUnitDetail(int id) async {
    final row = await _supabase
        .from('unit_kontrakan')
        .select('*, foto_unit(*)')
        .eq('id', id)
        .single();
    return {'data': Map<String, dynamic>.from(row)};
  }

  // Menambahkan data unit baru ke tabel public.unit_kontrakan
  Future<JsonMap> createUnit(JsonMap payload) async {
    try {
      final row = await _supabase
          .from('unit_kontrakan')
          .insert(payload)
          .select('*, foto_unit(*)')
          .single();
      return {'data': Map<String, dynamic>.from(row)};
    } on PostgrestException catch (e) {
      throw Exception(_mapUnitPostgrestError(e, isCreate: true));
    }
  }

  // Memperbarui data unit berdasarkan ID pada tabel public.unit_kontrakan
  Future<JsonMap> updateUnit(int id, JsonMap payload) async {
    try {
      final row = await _supabase
          .from('unit_kontrakan')
          .update(payload)
          .eq('id', id)
          .select('*, foto_unit(*)')
          .single();
      return {'data': Map<String, dynamic>.from(row)};
    } on PostgrestException catch (e) {
      throw Exception(_mapUnitPostgrestError(e));
    }
  }

  // Menghapus unit beserta pembersihan seluruh berkas foto terkait di bucket unit-public
  Future<JsonMap> deleteUnit(int id) async {
    // Mengambil daftar file_path foto unit sebelum baris unit dihapus
    final fotoRows = await _supabase
        .from('foto_unit')
        .select('file_path')
        .eq('unit_id', id);
    final filePaths = (fotoRows as List)
        .map((row) => row['file_path']?.toString() ?? '')
        .where((path) => path.isNotEmpty)
        .toList();

    try {
      await _supabase.from('unit_kontrakan').delete().eq('id', id);
    } on PostgrestException catch (e) {
      // Kode 23503 berarti unit masih dirujuk oleh tabel kontrak
      if (e.code == '23503') {
        throw Exception(
          'Unit tidak dapat dihapus karena masih memiliki riwayat kontrak.',
        );
      }
      throw Exception(_mapUnitPostgrestError(e));
    }

    // Menghapus seluruh file foto dari bucket unit-public setelah baris unit berhasil terhapus
    if (filePaths.isNotEmpty) {
      try {
        await _supabase.storage
            .from(SupabaseConfig.unitPublicBucket)
            .remove(filePaths);
      } catch (_) {
        // Mengabaikan kegagalan pembersihan storage agar penghapusan unit tetap sukses
      }
    }

    return {'status': 'success'};
  }

  // Mengunggah foto unit ke bucket unit-public memakai Uint8List lalu mencatat metadata di foto_unit
  Future<JsonMap> uploadFotoUnit(
    int unitId, {
    required Uint8List bytes,
    required String filename,
    String? keterangan,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final sanitizedName = _sanitizeFileName(filename);
    final storagePath = 'units/$unitId/${timestamp}_$sanitizedName';
    final contentType = _resolveImageContentType(filename);

    // Mengunggah biner gambar ke bucket publik unit-public
    await _supabase.storage
        .from(SupabaseConfig.unitPublicBucket)
        .uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );

    // Mencatat path dan keterangan foto pada tabel public.foto_unit
    try {
      final row = await _supabase
          .from('foto_unit')
          .insert({
            'unit_id': unitId,
            'file_path': storagePath,
            'keterangan': keterangan,
          })
          .select()
          .single();
      return {'data': Map<String, dynamic>.from(row)};
    } catch (e) {
      // Menghapus kembali berkas yang sudah terunggah agar tidak menjadi orphan file
      try {
        await _supabase.storage
            .from(SupabaseConfig.unitPublicBucket)
            .remove([storagePath]);
      } catch (_) {}
      if (e is PostgrestException) {
        throw Exception('Gagal menyimpan data foto unit.');
      }
      rethrow;
    }
  }

  // Menghapus baris foto di public.foto_unit dan berkas fisiknya di bucket unit-public
  Future<JsonMap> deleteFotoUnit(int unitId, int fotoId) async {
    // Mengambil file_path foto terlebih dahulu sebelum dihapus dari database
    final fotoRow = await _supabase
        .from('foto_unit')
        .select('file_path')
        .eq('id', fotoId)
        .eq('unit_id', unitId)
        .maybeSingle();

    final filePath = fotoRow?['file_path']?.toString() ?? '';

    await _supabase
        .from('foto_unit')
        .delete()
        .eq('id', fotoId)
        .eq('unit_id', unitId);

    // Menghapus file fisik dari bucket unit-public bila path tersedia
    if (filePath.isNotEmpty) {
      try {
        await _supabase.storage
            .from(SupabaseConfig.unitPublicBucket)
            .remove([filePath]);
      } catch (_) {
        // Mengabaikan error storage agar penghapusan catatan foto tetap selesai
      }
    }

    return {'status': 'success'};
  }

  // Membersihkan nama file agar aman digunakan sebagai path Supabase Storage
  String _sanitizeFileName(String rawFilename) {
    final baseName = rawFilename.trim().split('/').last.split('\\').last;
    final cleaned = baseName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return cleaned.isEmpty ? 'foto_unit.jpg' : cleaned;
  }

  // Menentukan MIME type gambar berdasarkan ekstensi berkas
  String _resolveImageContentType(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }

  // Menerjemahkan error PostgreSQL pada tabel unit_kontrakan menjadi pesan ramah bahasa Indonesia
  String _mapUnitPostgrestError(PostgrestException e, {bool isCreate = false}) {
    if (e.code == '23505') {
      return 'Kode unit sudah digunakan. Silakan gunakan kode unit lain.';
    }
    if (e.code == '23503') {
      return 'Unit tidak dapat dihapus karena masih memiliki riwayat kontrak.';
    }
    return isCreate
        ? 'Unit belum berhasil ditambahkan. Periksa kembali data yang diisi.'
        : 'Perubahan unit belum berhasil disimpan.';
  }

  // Mengambil daftar verifikasi identitas penyewa beserta relasi profil users dari Supabase
  Future<JsonMap> getVerifikasi({String? status}) async {
    try {
      var query = _supabase
          .from('verifikasi_penyewa')
          .select('*, users(id, nama_lengkap, email, no_hp, role)');
      if (status != null && status.trim().isNotEmpty) {
        query = query.eq('status_verifikasi', status.trim());
      }
      final rows = await query.order('created_at', ascending: false);
      return {'data': List<Map<String, dynamic>>.from(rows)};
    } on PostgrestException catch (_) {
      throw Exception(
        'Data verifikasi penyewa belum dapat dimuat. Silakan coba lagi.',
      );
    }
  }

  // Memperbarui status verifikasi identitas (disetujui/ditolak) beserta catatan revisi dan waktu verifikasi
  Future<JsonMap> updateStatusVerifikasi(
    int id, {
    required String status,
    String? catatanRevisi,
  }) async {
    final normalizedStatus = status.trim();
    if (normalizedStatus != 'disetujui' && normalizedStatus != 'ditolak') {
      throw Exception('Status verifikasi tidak valid.');
    }

    final trimmedCatatan = catatanRevisi?.trim();
    if (normalizedStatus == 'ditolak' &&
        (trimmedCatatan == null || trimmedCatatan.isEmpty)) {
      throw Exception('Catatan revisi wajib diisi saat menolak verifikasi.');
    }

    final payload = <String, dynamic>{
      'status_verifikasi': normalizedStatus,
      'catatan_revisi': normalizedStatus == 'disetujui' ? null : trimmedCatatan,
      'verified_at': normalizedStatus == 'disetujui'
          ? DateTime.now().toUtc().toIso8601String()
          : null,
    };

    try {
      final row = await _supabase
          .from('verifikasi_penyewa')
          .update(payload)
          .eq('id', id)
          .select('*, users(id, nama_lengkap, email, no_hp, role)')
          .single();
      return {'data': Map<String, dynamic>.from(row)};
    } on PostgrestException catch (_) {
      throw Exception(
        'Status verifikasi belum berhasil diperbarui. Silakan coba lagi.',
      );
    }
  }

  // Mengambil daftar kontrak sewa beserta relasi penyewa, verifikasi, dan unit dari Supabase
  Future<JsonMap> getKontrak({String? status}) async {
    try {
      var query = _supabase
          .from('kontrak_sewa')
          .select(
            '*, users(id, nama_lengkap, email, no_hp, role, verifikasi_penyewa(*)), unit_kontrakan(*)',
          );
      if (status != null && status.trim().isNotEmpty) {
        query = query.eq('status_kontrak', status.trim());
      }
      final rows = await query.order('created_at', ascending: false);
      return {'data': List<Map<String, dynamic>>.from(rows)};
    } on PostgrestException catch (_) {
      throw Exception(
        'Data kontrak penyewa belum dapat dimuat. Silakan coba lagi.',
      );
    }
  }

  // Mengambil daftar tagihan beserta riwayat pembayaran, kontrak, penyewa, dan unit dari Supabase
  Future<JsonMap> getTagihan({
    int? kontrakId,
    String? jenis,
    String? periode,
    String? status,
  }) async {
    try {
      var query = _supabase
          .from('tagihan')
          .select(
            '*, pembayaran(*), kontrak_sewa(id, user_id, unit_id, users(id, nama_lengkap, no_hp), unit_kontrakan(id, kode_unit, nama_unit))',
          );
      if (kontrakId != null) {
        query = query.eq('kontrak_id', kontrakId);
      }
      if (jenis != null && jenis.trim().isNotEmpty) {
        query = query.eq('jenis_tagihan', jenis.trim());
      }
      if (periode != null && periode.trim().isNotEmpty) {
        query = query.eq('periode', periode.trim());
      }
      if (status != null && status.trim().isNotEmpty) {
        query = query.eq('status_tagihan', status.trim());
      }
      final rows = await query.order('jatuh_tempo', ascending: false);
      return {'data': List<Map<String, dynamic>>.from(rows)};
    } on PostgrestException catch (_) {
      throw Exception('Data tagihan belum dapat dimuat. Silakan coba lagi.');
    }
  }

  // Mengonfirmasi pembayaran (disetujui/ditolak) melalui RPC Supabase konfirmasi_pembayaran
  Future<JsonMap> konfirmasiPembayaran(
    int pembayaranId, {
    required String status,
  }) async {
    final normalizedStatus = status.trim();
    if (normalizedStatus != 'disetujui' && normalizedStatus != 'ditolak') {
      throw Exception('Status konfirmasi pembayaran tidak valid.');
    }

    try {
      final result = await _supabase.rpc(
        'konfirmasi_pembayaran',
        params: {
          'p_pembayaran_id': pembayaranId,
          'p_status': normalizedStatus,
        },
      );
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }
      return {'status': 'success', 'data': result};
    } on PostgrestException catch (e) {
      throw Exception(
        e.message.trim().isNotEmpty
            ? e.message
            : 'Pembayaran belum berhasil dikonfirmasi. Silakan coba lagi.',
      );
    }
  }

  // Mengunduh biner berkas privat (Uint8List) dari bucket dokumen-privat Supabase Storage
  Future<Uint8List> downloadPrivateBytes(String path) async {
    final cleanPath = _normalizePrivateStoragePath(path);
    if (cleanPath.isEmpty) {
      throw Exception('Lokasi berkas tidak valid.');
    }
    try {
      return await _supabase.storage
          .from(SupabaseConfig.dokumenPrivatBucket)
          .download(cleanPath);
    } on StorageException catch (_) {
      throw Exception(
        'Berkas privat gagal dimuat. Pastikan berkas masih tersedia.',
      );
    }
  }

  // Membuat tautan sementara (signed URL) untuk akses PDF atau berkas privat di bucket dokumen-privat
  Future<String> createPrivateSignedUrl(
    String path, {
    int expiresIn = 300,
  }) async {
    final cleanPath = _normalizePrivateStoragePath(path);
    if (cleanPath.isEmpty) {
      throw Exception('Lokasi berkas tidak valid.');
    }
    try {
      return await _supabase.storage
          .from(SupabaseConfig.dokumenPrivatBucket)
          .createSignedUrl(cleanPath, expiresIn);
    } on StorageException catch (_) {
      throw Exception('Tautan berkas sementara belum dapat dibuat.');
    }
  }

  // Membersihkan awalan slash berlebih pada path bucket dokumen-privat
  String _normalizePrivateStoragePath(String rawPath) {
    var cleaned = rawPath.trim();
    while (cleaned.startsWith('/')) {
      cleaned = cleaned.substring(1);
    }
    return cleaned;
  }

  // Mengunggah PDF privat ke struktur 2 level {kategori}/{tenantUserId}/{nama_file}
  Future<String> uploadPrivatePdf({
    required String kategori,
    required String tenantUserId,
    required Uint8List bytes,
    required String filename,
  }) async {
    const maxBytes = 5 * 1024 * 1024;
    if (tenantUserId.trim().isEmpty) {
      throw Exception('ID penyewa tidak valid untuk penyimpanan dokumen.');
    }
    if (bytes.isEmpty) {
      throw Exception('Berkas PDF kosong dan tidak dapat diunggah.');
    }
    if (bytes.length > maxBytes) {
      throw Exception('Ukuran berkas PDF melebihi batas maksimal 5 MB.');
    }

    final cleanName = _sanitizeFileName(
      filename.toLowerCase().endsWith('.pdf') ? filename : '$filename.pdf',
    );
    final storagePath = SupabaseConfig.buildPrivatePath(
      kategori: kategori,
      userId: tenantUserId.trim(),
      namaFile: cleanName,
    );

    try {
      await _supabase.storage
          .from(SupabaseConfig.dokumenPrivatBucket)
          .uploadBinary(
            storagePath,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'application/pdf',
              upsert: false,
            ),
          );
      return storagePath;
    } on StorageException catch (_) {
      throw Exception(
        'Berkas PDF belum berhasil diunggah ke penyimpanan privat.',
      );
    }
  }

  // Mengunggah PDF perjanjian sewa baru, memperbarui kontrak_sewa, lalu menghapus berkas lama
  Future<String> uploadPerjanjianPdf(
    int kontrakId, {
    required String tenantUserId,
    required Uint8List bytes,
    required String filename,
  }) async {
    final existing = await _supabase
        .from('kontrak_sewa')
        .select('dokumen_perjanjian_path')
        .eq('id', kontrakId)
        .maybeSingle();
    final oldPath = existing?['dokumen_perjanjian_path']?.toString() ?? '';

    final newPath = await uploadPrivatePdf(
      kategori: 'perjanjian',
      tenantUserId: tenantUserId,
      bytes: bytes,
      filename: filename,
    );

    try {
      await _supabase
          .from('kontrak_sewa')
          .update({'dokumen_perjanjian_path': newPath})
          .eq('id', kontrakId);
    } on PostgrestException catch (_) {
      await _safeRemovePrivateFile(newPath);
      throw Exception(
        'Lokasi dokumen perjanjian belum berhasil disimpan ke database.',
      );
    }

    if (oldPath.isNotEmpty && oldPath != newPath) {
      await _safeRemovePrivateFile(oldPath);
    }
    return newPath;
  }

  // Menyimpan Bundel PDF Pak RT ke folder pdf_rt/<tenantUserId>/ lalu memperbarui kontrak_sewa
  Future<String> simpanPdfRt(
    int kontrakId, {
    required String tenantUserId,
    required Uint8List bytes,
    required String filename,
  }) async {
    final existing = await _supabase
        .from('kontrak_sewa')
        .select('pdf_rt_path')
        .eq('id', kontrakId)
        .maybeSingle();
    final oldPath = existing?['pdf_rt_path']?.toString() ?? '';

    final newPath = await uploadPrivatePdf(
      kategori: 'pdf_rt',
      tenantUserId: tenantUserId,
      bytes: bytes,
      filename: filename,
    );

    try {
      await _supabase
          .from('kontrak_sewa')
          .update({'pdf_rt_path': newPath})
          .eq('id', kontrakId);
    } on PostgrestException catch (_) {
      await _safeRemovePrivateFile(newPath);
      throw Exception(
        'Lokasi bundel PDF Pak RT belum berhasil disimpan ke database.',
      );
    }

    if (oldPath.isNotEmpty && oldPath != newPath) {
      await _safeRemovePrivateFile(oldPath);
    }
    return newPath;
  }

  // Menyimpan Kuitansi Digital PDF ke folder kuitansi/<tenantUserId>/ lalu memperbarui pembayaran
  Future<String> simpanKuitansiPdf(
    int pembayaranId, {
    required String tenantUserId,
    required Uint8List bytes,
    required String nomorKuitansi,
  }) async {
    final existing = await _supabase
        .from('pembayaran')
        .select('file_kuitansi_path')
        .eq('id', pembayaranId)
        .maybeSingle();
    final oldPath = existing?['file_kuitansi_path']?.toString() ?? '';

    final safeNomor = nomorKuitansi.trim().isEmpty
        ? 'kwt_$pembayaranId'
        : nomorKuitansi.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final newPath = await uploadPrivatePdf(
      kategori: 'kuitansi',
      tenantUserId: tenantUserId,
      bytes: bytes,
      filename: 'kuitansi_$safeNomor.pdf',
    );

    try {
      await _supabase
          .from('pembayaran')
          .update({'file_kuitansi_path': newPath})
          .eq('id', pembayaranId);
    } on PostgrestException catch (_) {
      await _safeRemovePrivateFile(newPath);
      throw Exception(
        'Lokasi file kuitansi belum berhasil disimpan ke database.',
      );
    }

    if (oldPath.isNotEmpty && oldPath != newPath) {
      await _safeRemovePrivateFile(oldPath);
    }
    return newPath;
  }

  // Menghapus berkas privat lama atau orphan secara best-effort tanpa memutus alur utama
  Future<void> _safeRemovePrivateFile(String path) async {
    final cleanPath = _normalizePrivateStoragePath(path);
    if (cleanPath.isEmpty) return;
    try {
      await _supabase.storage
          .from(SupabaseConfig.dokumenPrivatBucket)
          .remove([cleanPath]);
    } catch (_) {}
  }

  // Mengambil daftar transaksi arus kas dan ringkasan bulanan dari Supabase
  Future<ArusKasResponse> getArusKas({String? bulan}) async {
    final periode = _resolvePeriodeDashboard(bulan);
    final rentang = _hitungRentangTanggalBulan(periode);

    try {
      // Menarik transaksi dalam rentang bulan terpilih beserta relasi pembuat
      final rows = await _supabase
          .from('transaksi_keuangan')
          .select('*, creator:users!created_by(id, nama_lengkap, email, no_hp, role)')
          .gte('tanggal', rentang.startDate)
          .lt('tanggal', rentang.endDate)
          .order('tanggal', ascending: false)
          .order('id', ascending: false);

      final items = (rows as List)
          .whereType<Map>()
          .map(
            (row) => TransaksiKeuanganModel.fromJson(
              Map<String, dynamic>.from(row),
            ),
          )
          .toList();

      // Menghitung total pemasukan, pengeluaran, dan keuntungan bersih
      double totalPemasukan = 0;
      double totalPengeluaran = 0;
      for (final item in items) {
        if (item.jenis == 'pemasukan') {
          totalPemasukan += item.nominal;
        } else if (item.jenis == 'pengeluaran') {
          totalPengeluaran += item.nominal;
        }
      }

      return ArusKasResponse(
        periode: periode,
        pemasukan: totalPemasukan,
        pengeluaran: totalPengeluaran,
        keuntunganBersih: totalPemasukan - totalPengeluaran,
        items: items,
      );
    } on PostgrestException catch (_) {
      throw Exception(
        'Data arus kas belum dapat dimuat. Silakan coba lagi.',
      );
    }
  }

  // Alias kompatibel untuk pemanggil lama getKeuangan
  Future<ArusKasResponse> getKeuangan({String? bulan}) =>
      getArusKas(bulan: bulan);

  // Menambahkan transaksi keuangan manual baru dengan created_by dari sesi login aktif
  Future<TransaksiKeuanganModel> createTransaksi(
    Map<String, dynamic> payload,
  ) async {
    final currentUserId = _supabase.auth.currentUser?.id;
    if (currentUserId == null || currentUserId.isEmpty) {
      throw Exception('Sesi login tidak valid. Silakan masuk kembali.');
    }

    final insertPayload = <String, dynamic>{
      ...payload,
      'created_by': currentUserId,
    };

    try {
      final row = await _supabase
          .from('transaksi_keuangan')
          .insert(insertPayload)
          .select('*, creator:users!created_by(id, nama_lengkap, email, no_hp, role)')
          .single();
      return TransaksiKeuanganModel.fromJson(Map<String, dynamic>.from(row));
    } on PostgrestException catch (_) {
      throw Exception(
        'Transaksi keuangan belum berhasil disimpan. Periksa kembali data yang diisi.',
      );
    }
  }

  // Alias kompatibel untuk menambahkan transaksi keuangan manual
  Future<TransaksiKeuanganModel> createKeuangan({
    required String jenis,
    required String kategori,
    required double nominal,
    required String deskripsi,
    required String tanggal,
  }) => createTransaksi({
    'jenis': jenis,
    'kategori': kategori,
    'nominal': nominal,
    'deskripsi': deskripsi,
    'tanggal': tanggal,
  });

  // Memperbarui transaksi keuangan manual (menolak transaksi otomatis dari konfirmasi pembayaran)
  Future<TransaksiKeuanganModel> updateTransaksi(
    int id,
    Map<String, dynamic> payload,
  ) async {
    try {
      final existing = await _supabase
          .from('transaksi_keuangan')
          .select('id, pembayaran_id')
          .eq('id', id)
          .maybeSingle();
      if (existing == null) {
        throw Exception('Transaksi tidak ditemukan.');
      }
      if (existing['pembayaran_id'] != null) {
        throw Exception(
          'Transaksi otomatis dari pembayaran tidak dapat diubah secara manual.',
        );
      }

      final row = await _supabase
          .from('transaksi_keuangan')
          .update(payload)
          .eq('id', id)
          .select('*, creator:users!created_by(id, nama_lengkap, email, no_hp, role)')
          .single();
      return TransaksiKeuanganModel.fromJson(Map<String, dynamic>.from(row));
    } on PostgrestException catch (_) {
      throw Exception(
        'Perubahan transaksi belum berhasil disimpan. Silakan coba lagi.',
      );
    }
  }

  // Alias kompatibel untuk memperbarui transaksi keuangan manual
  Future<TransaksiKeuanganModel> updateKeuangan(
    int id, {
    required String jenis,
    required String kategori,
    required double nominal,
    required String deskripsi,
    required String tanggal,
  }) => updateTransaksi(id, {
    'jenis': jenis,
    'kategori': kategori,
    'nominal': nominal,
    'deskripsi': deskripsi,
    'tanggal': tanggal,
  });

  // Menghapus transaksi keuangan manual (menolak transaksi otomatis dari konfirmasi pembayaran)
  Future<void> deleteTransaksi(int id) async {
    try {
      final existing = await _supabase
          .from('transaksi_keuangan')
          .select('id, pembayaran_id')
          .eq('id', id)
          .maybeSingle();
      if (existing == null) {
        throw Exception('Transaksi tidak ditemukan.');
      }
      if (existing['pembayaran_id'] != null) {
        throw Exception(
          'Transaksi otomatis dari pembayaran tidak dapat dihapus secara manual.',
        );
      }

      await _supabase.from('transaksi_keuangan').delete().eq('id', id);
    } on PostgrestException catch (_) {
      throw Exception(
        'Transaksi belum berhasil dihapus. Silakan coba lagi.',
      );
    }
  }

  // Alias kompatibel untuk menghapus transaksi keuangan manual
  Future<void> deleteKeuangan(int id) => deleteTransaksi(id);

  // Menerbitkan tagihan iuran sampah massal melalui RPC Supabase generate_tagihan_sampah
  Future<GenerateSampahResult> generateTagihanSampah({
    required String periode,
    double nominal = 30000,
    String? jatuhTempo,
  }) async {
    final cleanPeriode = periode.trim();
    final cleanJatuhTempo = jatuhTempo?.trim();

    try {
      final result = await _supabase.rpc(
        'generate_tagihan_sampah',
        params: {
          'p_periode': cleanPeriode,
          'p_nominal': nominal,
          if (cleanJatuhTempo != null && cleanJatuhTempo.isNotEmpty)
            'p_jatuh_tempo': cleanJatuhTempo,
        },
      );
      final createdCount = FormatHelper.toIntSafe(result);
      return GenerateSampahResult(
        periode: cleanPeriode,
        createdCount: createdCount,
        skippedCount: 0,
        message: createdCount > 0
            ? 'Berhasil menerbitkan $createdCount tagihan sampah baru.'
            : 'Tidak ada tagihan baru yang diterbitkan untuk periode $cleanPeriode.',
      );
    } on PostgrestException catch (e) {
      throw Exception(
        e.message.trim().isNotEmpty
            ? e.message
            : 'Tagihan sampah belum berhasil diterbitkan. Silakan coba lagi.',
      );
    }
  }

  // Mencatat reminder_sent_at di public.tagihan dan membuat tautan wa.me siap kirim
  Future<RemindWaResult> kirimPengingatWaTagihan(TagihanModel tagihan) async {
    final normalizedPhone = _normalizeWaNumber(tagihan.noHpPenyewa);
    if (normalizedPhone == null) {
      throw Exception(
        'Nomor WhatsApp penyewa belum tersedia atau formatnya tidak valid.',
      );
    }

    final nowUtc = DateTime.now().toUtc();
    final isoNow = nowUtc.toIso8601String();

    try {
      await _supabase
          .from('tagihan')
          .update({'reminder_sent_at': isoNow})
          .eq('id', tagihan.id);
    } on PostgrestException catch (_) {
      throw Exception(
        'Waktu pengingat tagihan belum berhasil dicatat. Silakan coba lagi.',
      );
    }

    // Menyusun pesan pengingat tagihan ramah berbahasa Indonesia
    final nama = tagihan.namaPenyewa.trim().isEmpty
        ? 'Bapak/Ibu Penyewa'
        : tagihan.namaPenyewa.trim();
    final unitText = tagihan.kodeUnit.trim().isEmpty
        ? ''
        : ' (Unit ${tagihan.kodeUnit.trim()})';
    final jenisLabel = tagihan.jenisTagihan.replaceAll('_', ' ');
    final sisaTagihan = tagihan.sisaPembayaran > 0
        ? tagihan.sisaPembayaran
        : tagihan.nominal;
    final jatuhTempoText = tagihan.jatuhTempo == null
        ? '-'
        : '${tagihan.jatuhTempo!.day.toString().padLeft(2, '0')}/'
            '${tagihan.jatuhTempo!.month.toString().padLeft(2, '0')}/'
            '${tagihan.jatuhTempo!.year}';
    final message =
        'Halo $nama$unitText, mohon izin mengingatkan tagihan $jenisLabel '
        'periode ${tagihan.periode} sebesar ${FormatHelper.rupiah(sisaTagihan)} '
        'dengan jatuh tempo $jatuhTempoText. Terima kasih.';
    final waLink =
        'https://wa.me/$normalizedPhone?text=${Uri.encodeComponent(message)}';

    return RemindWaResult(
      tagihanId: tagihan.id,
      mode: 'wa_me',
      waLink: waLink,
      reminderSentAt: nowUtc,
      message: message,
    );
  }

  // Mengambil detail tagihan berdasarkan ID lalu menyiapkan pengingat WhatsApp
  Future<RemindWaResult> remindTagihanWa(int tagihanId) async {
    try {
      final row = await _supabase
          .from('tagihan')
          .select(
            '*, pembayaran(*), kontrak_sewa(id, user_id, unit_id, users(id, nama_lengkap, no_hp), unit_kontrakan(id, kode_unit, nama_unit))',
          )
          .eq('id', tagihanId)
          .single();
      return await kirimPengingatWaTagihan(
        TagihanModel.fromJson(Map<String, dynamic>.from(row)),
      );
    } on PostgrestException catch (_) {
      throw Exception(
        'Data tagihan untuk pengingat WhatsApp belum dapat dimuat.',
      );
    }
  }

  // Menormalisasi nomor HP Indonesia menjadi format kode negara 62 tanpa simbol non-digit
  String? _normalizeWaNumber(String rawPhone) {
    var digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    if (digits.startsWith('0')) {
      digits = '62${digits.substring(1)}';
    } else if (!digits.startsWith('62')) {
      digits = '62$digits';
    }
    if (digits.length < 10 || digits.length > 15) return null;
    return digits;
  }

  // Mengambil daftar laporan kerusakan beserta relasi kontrak, penyewa, dan unit dari Supabase
  Future<List<KomplainModel>> getKomplain({String? status}) async {
    final cleanedStatus = status?.trim();
    try {
      var query = _supabase
          .from('laporan_kerusakan')
          .select(
            '*, kontrak_sewa(id, user_id, unit_id, users(id, nama_lengkap, no_hp), unit_kontrakan(id, kode_unit, nama_unit))',
          );
      if (cleanedStatus != null && cleanedStatus.isNotEmpty) {
        query = query.eq('status', cleanedStatus);
      }
      final rows = await query
          .order('created_at', ascending: false)
          .order('id', ascending: false);
      return (rows as List)
          .whereType<Map>()
          .map(
            (item) => KomplainModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } on PostgrestException catch (_) {
      throw Exception(
        'Daftar komplain belum dapat dimuat. Silakan coba lagi.',
      );
    }
  }

  // Memperbarui status laporan kerusakan berurutan (menunggu -> diproses -> selesai)
  Future<KomplainModel> updateStatusKomplain(
    int id, {
    required String status,
    String? catatanAdmin,
  }) async {
    final cleanStatus = status.trim();
    final catatan = catatanAdmin?.trim();
    final payload = <String, dynamic>{
      'status': cleanStatus,
      if (catatan != null && catatan.isNotEmpty) 'catatan_admin': catatan,
    };

    try {
      final row = await _supabase
          .from('laporan_kerusakan')
          .update(payload)
          .eq('id', id)
          .select(
            '*, kontrak_sewa(id, user_id, unit_id, users(id, nama_lengkap, no_hp), unit_kontrakan(id, kode_unit, nama_unit))',
          )
          .single();
      return KomplainModel.fromJson(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      // Menyampaikan pesan validasi transisi status dari trigger database secara ramah
      throw Exception(
        e.message.trim().isNotEmpty
            ? e.message.trim()
            : 'Status komplain belum berhasil diperbarui. Pastikan urutan status benar.',
      );
    }
  }

  // Mengambil daftar papan pengumuman terbaru beserta profil pembuat dari Supabase
  Future<List<PengumumanModel>> getPengumuman() async {
    try {
      final rows = await _supabase
          .from('pengumuman')
          .select('*, creator:users!created_by(id, nama_lengkap, email, no_hp, role)')
          .order('created_at', ascending: false)
          .order('id', ascending: false);
      return (rows as List)
          .whereType<Map>()
          .map(
            (item) => PengumumanModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } on PostgrestException catch (_) {
      throw Exception(
        'Daftar pengumuman belum dapat dimuat. Silakan coba lagi.',
      );
    }
  }

  // Menambahkan pengumuman baru dengan created_by dari sesi login admin aktif
  Future<PengumumanModel> createPengumuman({
    required String judul,
    required String isi,
  }) async {
    final currentUserId = _supabase.auth.currentUser?.id;
    if (currentUserId == null || currentUserId.isEmpty) {
      throw Exception('Sesi login tidak valid. Silakan masuk kembali.');
    }

    try {
      final row = await _supabase
          .from('pengumuman')
          .insert({
            'judul': judul.trim(),
            'isi': isi.trim(),
            'created_by': currentUserId,
          })
          .select('*, creator:users!created_by(id, nama_lengkap, email, no_hp, role)')
          .single();
      return PengumumanModel.fromJson(Map<String, dynamic>.from(row));
    } on PostgrestException catch (_) {
      throw Exception(
        'Pengumuman belum berhasil ditambahkan. Silakan coba lagi.',
      );
    }
  }

  // Memperbarui judul dan isi pengumuman yang sudah ada di Supabase
  Future<PengumumanModel> updatePengumuman(
    int id, {
    required String judul,
    required String isi,
  }) async {
    try {
      final row = await _supabase
          .from('pengumuman')
          .update({'judul': judul.trim(), 'isi': isi.trim()})
          .eq('id', id)
          .select('*, creator:users!created_by(id, nama_lengkap, email, no_hp, role)')
          .single();
      return PengumumanModel.fromJson(Map<String, dynamic>.from(row));
    } on PostgrestException catch (_) {
      throw Exception(
        'Perubahan pengumuman belum berhasil disimpan. Silakan coba lagi.',
      );
    }
  }

  // Menghapus pengumuman dari tabel public.pengumuman berdasarkan ID
  Future<void> deletePengumuman(int id) async {
    try {
      await _supabase.from('pengumuman').delete().eq('id', id);
    } on PostgrestException catch (_) {
      throw Exception(
        'Pengumuman belum berhasil dihapus. Silakan coba lagi.',
      );
    }
  }
}
