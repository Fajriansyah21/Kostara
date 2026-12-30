import 'dart:typed_data';

import '../models/komplain_model.dart';
import '../models/pengumuman_model.dart';
import '../models/transaksi_keuangan_model.dart';
import 'api_service.dart';

typedef JsonMap = Map<String, dynamic>;

class AdminService {
  final ApiService _api = ApiService();

  Future<JsonMap> getUnits({String? status}) async {
    final query = <String, String>{};
    if (status != null && status.isNotEmpty) {
      query['status'] = status;
    }
    return _api.get('/units', query: query);
  }

  Future<JsonMap> getUnitDetail(int id) async {
    return _api.get('/units/$id');
  }

  Future<JsonMap> createUnit(JsonMap payload) async {
    return _api.post('/admin/units', payload);
  }

  Future<JsonMap> updateUnit(int id, JsonMap payload) async {
    return _api.put('/admin/units/$id', payload);
  }

  Future<JsonMap> deleteUnit(int id) async {
    return _api.delete('/admin/units/$id');
  }

  Future<JsonMap> uploadFotoUnit(int unitId, {
    required Uint8List bytes,
    required String filename,
    String? keterangan,
  }) async {
    return _api.postMultipart(
      '/admin/units/$unitId/foto',
      fields: keterangan != null ? {'keterangan': keterangan} : null,
      fileFieldName: 'foto',
      fileBytes: bytes,
      fileName: filename,
    );
  }

  Future<JsonMap> deleteFotoUnit(int unitId, int fotoId) async {
    return _api.delete('/admin/units/$unitId/foto/$fotoId');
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
