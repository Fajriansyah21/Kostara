import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kontrak_model.dart';
import '../models/tagihan_model.dart';
import '../models/verifikasi_model.dart';
import '../services/admin_service.dart';
import '../services/api_service.dart';

// Provider manajemen state untuk data penghuni, verifikasi identitas, kontrak, tagihan, dan pembayaran
class PenghuniProvider extends ChangeNotifier {
  final AdminService _adminService;
  final ApiService _api;

  List<VerifikasiModel> _verifikasiList = [];
  List<KontrakModel> _kontrakList = [];
  List<TagihanModel> _tagihanList = [];
  bool _isLoading = false;
  String? _errorMessage;

  PenghuniProvider({AdminService? adminService, ApiService? apiService})
    : _adminService = adminService ?? AdminService(),
      _api = apiService ?? ApiService();

  List<VerifikasiModel> get verifikasiList => _verifikasiList;
  List<KontrakModel> get kontrakList => _kontrakList;
  List<TagihanModel> get tagihanList => _tagihanList;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Mengambil daftar tagihan yang terkait dengan ID kontrak tertentu
  List<TagihanModel> tagihanByKontrak(int kontrakId) =>
      _tagihanList.where((tagihan) => tagihan.kontrakId == kontrakId).toList();

  // Menghitung jumlah verifikasi penyewa yang sedang menunggu peninjauan admin
  int get pendingVerifikasiCount => _verifikasiList
      .where((item) => item.statusVerifikasi == 'menunggu')
      .length;

  // Menghitung jumlah pembayaran yang sedang menunggu konfirmasi admin
  int get pendingPembayaranCount => _tagihanList
      .expand((tagihan) => tagihan.pembayaran)
      .where((pembayaran) => pembayaran.statusKonfirmasi == 'menunggu')
      .length;

  // Memuat seluruh data verifikasi, kontrak, dan tagihan dari Supabase secara paralel
  Future<void> fetchAll({
    String? statusVerifikasi,
    String? statusKontrak,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _adminService.getVerifikasi(status: statusVerifikasi),
        _adminService.getKontrak(status: statusKontrak),
        _adminService.getTagihan(),
      ]);

      _verifikasiList = _dataList(
        results[0],
      ).map(VerifikasiModel.fromJson).toList();
      _kontrakList = _dataList(results[1]).map(KontrakModel.fromJson).toList();
      _tagihanList = _dataList(results[2]).map(TagihanModel.fromJson).toList();
    } on PostgrestException catch (e) {
      _errorMessage = _friendlyPostgrestMessage(e);
    } on StorageException catch (_) {
      _errorMessage = 'Berkas privat belum dapat diakses saat ini.';
    } catch (e) {
      _errorMessage = _cleanErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Mengekstrak daftar objek Map dari key 'data' secara defensif
  List<Map<String, dynamic>> _dataList(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! List) return const [];
    return data.whereType<Map>().map(Map<String, dynamic>.from).toList();
  }

  // Memperbarui status verifikasi identitas penyewa di Supabase lalu memuat ulang state
  Future<String?> updateStatusVerifikasi(
    int id, {
    required String status,
    String? catatanRevisi,
  }) async {
    try {
      await _adminService.updateStatusVerifikasi(
        id,
        status: status,
        catatanRevisi: catatanRevisi,
      );
      await fetchAll();
      return null;
    } on PostgrestException catch (e) {
      return _friendlyPostgrestMessage(e);
    } catch (e) {
      return _cleanErrorMessage(e);
    }
  }

  // Mengonfirmasi pembayaran melalui RPC konfirmasi_pembayaran lalu me-refresh seluruh data
  Future<String?> konfirmasiPembayaran(
    int pembayaranId, {
    required String statusKonfirmasi,
  }) async {
    try {
      await _adminService.konfirmasiPembayaran(
        pembayaranId,
        status: statusKonfirmasi,
      );
      await fetchAll();
      return null;
    } on PostgrestException catch (e) {
      return _friendlyPostgrestMessage(e);
    } catch (e) {
      return _cleanErrorMessage(e);
    }
  }

  // Mengunggah dokumen PDF perjanjian sewa (masih memakai layanan lama sampai migrasi penuh)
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
    } catch (e) {
      return _cleanErrorMessage(e);
    }
  }

  // Membuat bundel PDF laporan Pak RT (masih memakai layanan lama sampai migrasi penuh)
  Future<({String? pdfRtUrl, String? error})> generatePdfRt(
    int kontrakId,
  ) async {
    try {
      final res = await _api.post('/admin/kontrak/$kontrakId/pdf-rt', {});
      final url = (res['data'] as Map<String, dynamic>?)?['pdf_rt_url']
          ?.toString();
      await fetchAll();
      return (pdfRtUrl: url, error: null);
    } on ApiException catch (e) {
      return (pdfRtUrl: null, error: e.message);
    } catch (e) {
      return (pdfRtUrl: null, error: _cleanErrorMessage(e));
    }
  }

  // Mengunduh bytes berkas privat dari bucket dokumen-privat Supabase Storage
  Future<Uint8List> fetchPrivateBytes(String path) =>
      _adminService.downloadPrivateBytes(path);

  // Membuat signed URL sementara untuk berkas privat di bucket dokumen-privat
  Future<String> createPrivateSignedUrl(String path, {int expiresIn = 300}) =>
      _adminService.createPrivateSignedUrl(path, expiresIn: expiresIn);

  // Menyederhanakan pesan error PostgREST agar ramah dibaca pengguna
  String _friendlyPostgrestMessage(PostgrestException error) {
    if (error.message.trim().isNotEmpty) {
      return error.message.trim();
    }
    return 'Data penghuni belum dapat diproses. Silakan coba lagi.';
  }

  // Menghapus awalan teknis 'Exception: ' agar pesan kesalahan rapi di antarmuka
  String _cleanErrorMessage(Object error) {
    final text = error.toString();
    if (text.startsWith('Exception: ')) {
      return text.substring('Exception: '.length);
    }
    return 'Terjadi kendala saat memproses data penghuni. Silakan coba lagi.';
  }

  // Mengosongkan state penghuni saat admin keluar dari aplikasi
  void clear() {
    _verifikasiList = [];
    _kontrakList = [];
    _tagihanList = [];
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }
}
