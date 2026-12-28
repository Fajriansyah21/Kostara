import 'dart:typed_data';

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
}
