import 'dart:typed_data';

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
}
