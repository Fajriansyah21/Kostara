import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/format_helper.dart';
import '../core/supabase_config.dart';
import '../models/komplain_model.dart';
import '../models/pengumuman_model.dart';
import '../models/transaksi_keuangan_model.dart';
import 'api_service.dart';

typedef JsonMap = Map<String, dynamic>;

class AdminService {
  final ApiService _api = ApiService();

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

  Future<ArusKasResponse> getKeuangan({String? bulan}) async {
    final res = await _api.get('/admin/keuangan',
        query: bulan != null && bulan.isNotEmpty ? {'bulan': bulan} : null);
    return ArusKasResponse.fromJson(res);
  }

  Future<TransaksiKeuanganModel> createKeuangan({
    required String jenis,
    required String kategori,
    required double nominal,
    required String deskripsi,
    required String tanggal,
  }) async {
    final res = await _api.post('/admin/keuangan', {
      'jenis': jenis,
      'kategori': kategori,
      'nominal': nominal,
      'deskripsi': deskripsi,
      'tanggal': tanggal,
    });
    return TransaksiKeuanganModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<TransaksiKeuanganModel> updateKeuangan(int id, {
    required String jenis,
    required String kategori,
    required double nominal,
    required String deskripsi,
    required String tanggal,
  }) async {
    final res = await _api.put('/admin/keuangan/$id', {
      'jenis': jenis,
      'kategori': kategori,
      'nominal': nominal,
      'deskripsi': deskripsi,
      'tanggal': tanggal,
    });
    return TransaksiKeuanganModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> deleteKeuangan(int id) async {
    await _api.delete('/admin/keuangan/$id');
  }

  Future<GenerateSampahResult> generateTagihanSampah({
    required String periode,
    required double nominal,
    required String jatuhTempo,
  }) async {
    final res = await _api.post('/admin/tagihan/generate-sampah', {
      'periode': periode,
      'nominal': nominal,
      'jatuh_tempo': jatuhTempo,
    });
    return GenerateSampahResult.fromJson(res);
  }

  Future<RemindWaResult> remindTagihanWa(int tagihanId) async {
    try {
      final res = await _api.post('/admin/tagihan/$tagihanId/remind-wa', {});
      return RemindWaResult.fromJson(res);
    } on ApiException catch (error) {
      final data = error.payload?['data'];
      final waLink = data is Map ? data['wa_link']?.toString() : null;
      if (waLink != null && waLink.isNotEmpty) {
        throw ApiException(
          error.statusCode,
          '${error.message} WhatsApp: $waLink',
          payload: error.payload,
        );
      }
      rethrow;
    }
  }

  Future<List<KomplainModel>> getKomplain({String? status}) async {
    final cleanedStatus = status?.trim();
    final res = await _api.get(
      '/admin/komplain',
      query: cleanedStatus == null || cleanedStatus.isEmpty
          ? null
          : {'status': cleanedStatus},
    );
    final data = res['data'];
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((item) => KomplainModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<KomplainModel> updateStatusKomplain(
    int id, {
    required String status,
    String? catatanAdmin,
  }) async {
    final catatan = catatanAdmin?.trim();
    final res = await _api.put('/admin/komplain/$id/status', {
      'status': status,
      if (catatan != null && catatan.isNotEmpty) 'catatan_admin': catatan,
    });
    return KomplainModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<List<PengumumanModel>> getPengumuman() async {
    final res = await _api.get('/pengumuman');
    final data = res['data'];
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((item) => PengumumanModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<PengumumanModel> createPengumuman({
    required String judul,
    required String isi,
  }) async {
    final res = await _api.post('/admin/pengumuman', {
      'judul': judul.trim(),
      'isi': isi.trim(),
    });
    return PengumumanModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<PengumumanModel> updatePengumuman(
    int id, {
    required String judul,
    required String isi,
  }) async {
    final res = await _api.put('/admin/pengumuman/$id', {
      'judul': judul.trim(),
      'isi': isi.trim(),
    });
    return PengumumanModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> deletePengumuman(int id) async {
    await _api.delete('/admin/pengumuman/$id');
  }
}
