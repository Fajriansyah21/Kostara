import 'package:flutter/foundation.dart';

import '../models/kontrak_model.dart';
import '../models/tagihan_model.dart';
import '../models/verifikasi_model.dart';
import '../services/api_service.dart';

class PenghuniProvider extends ChangeNotifier {
  final ApiService _api;

  List<VerifikasiModel> _verifikasiList = [];
  List<KontrakModel> _kontrakList = [];
  List<TagihanModel> _tagihanList = [];
  bool _isLoading = false;
  String? _errorMessage;

  PenghuniProvider({ApiService? apiService}) : _api = apiService ?? ApiService();

  List<VerifikasiModel> get verifikasiList => _verifikasiList;
  List<KontrakModel> get kontrakList => _kontrakList;
  List<TagihanModel> get tagihanList => _tagihanList;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<TagihanModel> tagihanByKontrak(int kontrakId) =>
      _tagihanList.where((tagihan) => tagihan.kontrakId == kontrakId).toList();

  int get pendingVerifikasiCount =>
      _verifikasiList.where((item) => item.statusVerifikasi == 'menunggu').length;

  int get pendingPembayaranCount => _tagihanList
      .expand((tagihan) => tagihan.pembayaran)
      .where((pembayaran) => pembayaran.statusKonfirmasi == 'menunggu')
      .length;

  Future<void> fetchAll({String? statusVerifikasi, String? statusKontrak}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final verifikasiQuery = <String, String>{};
    if (statusVerifikasi != null && statusVerifikasi.isNotEmpty) {
      verifikasiQuery['status'] = statusVerifikasi;
    }
    final kontrakQuery = <String, String>{};
    if (statusKontrak != null && statusKontrak.isNotEmpty) {
      kontrakQuery['status'] = statusKontrak;
    }

    try {
      final results = await Future.wait([
        _api.get(
          '/admin/verifikasi',
          query: verifikasiQuery.isEmpty ? null : verifikasiQuery,
        ),
        _api.get(
          '/admin/kontrak',
          query: kontrakQuery.isEmpty ? null : kontrakQuery,
        ),
        _api.get('/admin/tagihan'),
      ]);

      _verifikasiList = _dataList(results[0])
          .map(VerifikasiModel.fromJson)
          .toList();
      _kontrakList = _dataList(results[1]).map(KontrakModel.fromJson).toList();
      _tagihanList = _dataList(results[2]).map(TagihanModel.fromJson).toList();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<Map<String, dynamic>> _dataList(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! List) return const [];
    return data.whereType<Map>().map(Map<String, dynamic>.from).toList();
  }

  Future<String?> updateStatusVerifikasi(
    int id, {
    required String status,
    String? catatanRevisi,
  }) async {
    try {
      await _api.put('/admin/verifikasi/$id', {
        'status_verifikasi': status,
        'catatan_revisi': catatanRevisi,
      });
      await fetchAll();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> konfirmasiPembayaran(
    int pembayaranId, {
    required String statusKonfirmasi,
  }) async {
    try {
      await _api.put('/admin/pembayaran/$pembayaranId/konfirmasi', {
        'status_konfirmasi': statusKonfirmasi,
      });
      await fetchAll();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> uploadPerjanjianPdf(
    int kontrakId, {
    required Uint8List bytes,
    required String filename,
  }) async {
    try {
      await _api.postMultipartBytes(
        '/admin/kontrak/$kontrakId/perjanjian',
        fields: const {'_method': 'PUT'},
        fileField: 'dokumen',
        bytes: bytes,
        filename: filename,
      );
      await fetchAll();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<({String? pdfRtUrl, String? error})> generatePdfRt(int kontrakId) async {
    try {
      final res = await _api.post('/admin/kontrak/$kontrakId/pdf-rt', {});
      final url = (res['data'] as Map<String, dynamic>?)?['pdf_rt_url']
          ?.toString();
      await fetchAll();
      return (pdfRtUrl: url, error: null);
    } on ApiException catch (e) {
      return (pdfRtUrl: null, error: e.message);
    }
  }

  Future<Uint8List> fetchPrivateBytes(String urlOrPath) =>
      _api.getPrivateBytes(urlOrPath);

  void clear() {
    _verifikasiList = [];
    _kontrakList = [];
    _tagihanList = [];
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }
}
