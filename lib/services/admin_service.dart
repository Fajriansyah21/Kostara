import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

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
