import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kontrak_model.dart';
import '../models/pembayaran_model.dart';
import '../models/tagihan_model.dart';
import '../models/verifikasi_model.dart';
import '../services/admin_service.dart';
import '../services/pdf_generator_service.dart';

// Provider manajemen state untuk data penghuni, verifikasi identitas, kontrak, tagihan, pembayaran, dan dokumen privat
class PenghuniProvider extends ChangeNotifier {
  final AdminService _adminService;
  final PdfGeneratorService _pdfGenerator;

  List<VerifikasiModel> _verifikasiList = [];
  List<KontrakModel> _kontrakList = [];
  List<TagihanModel> _tagihanList = [];
  bool _isLoading = false;
  String? _errorMessage;

  PenghuniProvider({
    AdminService? adminService,
    PdfGeneratorService? pdfGenerator,
  }) : _adminService = adminService ?? AdminService(),
       _pdfGenerator = pdfGenerator ?? PdfGeneratorService();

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

  // Mengonfirmasi pembayaran via RPC lalu mencoba membuat kuitansi PDF secara best-effort saat disetujui
  Future<String?> konfirmasiPembayaran(
    int pembayaranId, {
    required String statusKonfirmasi,
    TagihanModel? tagihan,
    KontrakModel? kontrak,
    String? namaAdmin,
  }) async {
    try {
      await _adminService.konfirmasiPembayaran(
        pembayaranId,
        status: statusKonfirmasi,
      );
      await fetchAll();

      // Mencoba membuat dan menyimpan PDF kuitansi otomatis tanpa membatalkan konfirmasi bila gagal
      if (statusKonfirmasi == 'disetujui' &&
          tagihan != null &&
          kontrak != null) {
        try {
          final updatedTagihan = _tagihanList
              .where((t) => t.id == tagihan.id)
              .firstOrNull ??
              tagihan;
          final updatedPembayaran = updatedTagihan.pembayaran
              .where((p) => p.id == pembayaranId)
              .firstOrNull;
          if (updatedPembayaran != null) {
            await generateOrFetchKuitansiPdf(
              pembayaran: updatedPembayaran,
              tagihan: updatedTagihan,
              kontrak: kontrak,
              namaAdmin: namaAdmin ?? 'Pengelola Kostara',
            );
          }
        } catch (_) {
          // Kegagalan pembuatan PDF otomatis tidak menggagalkan konfirmasi pembayaran yang sudah sah
        }
      }
      return null;
    } on PostgrestException catch (e) {
      return _friendlyPostgrestMessage(e);
    } catch (e) {
      return _cleanErrorMessage(e);
    }
  }

  // Mengunggah dokumen PDF perjanjian sewa ke bucket dokumen-privat folder perjanjian/<tenantUserId>/
  Future<String?> uploadPerjanjianPdf(
    int kontrakId, {
    required String tenantUserId,
    required Uint8List bytes,
    required String filename,
  }) async {
    try {
      await _adminService.uploadPerjanjianPdf(
        kontrakId,
        tenantUserId: tenantUserId,
        bytes: bytes,
        filename: filename,
      );
      await fetchAll();
      return null;
    } on PostgrestException catch (e) {
      return _friendlyPostgrestMessage(e);
    } on StorageException catch (_) {
      return 'PDF perjanjian belum berhasil diunggah. Silakan coba lagi.';
    } catch (e) {
      return _cleanErrorMessage(e);
    }
  }

  // Membuat Bundel PDF Pak RT dari KTP, KK, dan Foto Wajah, menyimpannya ke pdf_rt/<tenantUserId>/, lalu mengembalikan bytes
  Future<({Uint8List? bytes, String? filename, String? error})>
      generateAndSavePdfRt(KontrakModel kontrak) async {
    try {
      final verif = kontrak.verifikasi;
      final ktpBytes = await _safeDownloadImage(verif?.fotoKtpPath);
      final kkBytes = await _safeDownloadImage(verif?.fotoKkPath);
      final wajahBytes = await _safeDownloadImage(verif?.fotoWajahPath);

      final pdfBytes = await _pdfGenerator.buildBundelRtPdf(
        kontrak: kontrak,
        ktpBytes: ktpBytes,
        kkBytes: kkBytes,
        wajahBytes: wajahBytes,
      );
      final kodeUnit = (kontrak.unit?.kodeUnit ?? 'unit').replaceAll(
        RegExp(r'[^a-zA-Z0-9_-]'),
        '_',
      );
      final filename = 'bundel_rt_$kodeUnit.pdf';

      await _adminService.simpanPdfRt(
        kontrak.id,
        tenantUserId: kontrak.userId,
        bytes: pdfBytes,
        filename: filename,
      );
      await _safeFetchAll();

      return (bytes: pdfBytes, filename: filename, error: null);
    } catch (e) {
      return (bytes: null, filename: null, error: _cleanErrorMessage(e));
    }
  }

  // Mengambil kuitansi PDF yang sudah tersimpan atau membuatnya baru lalu mengunggah ke kuitansi/<tenantUserId>/
  Future<({Uint8List? bytes, String? filename, String? error})>
      generateOrFetchKuitansiPdf({
    required PembayaranModel pembayaran,
    required TagihanModel tagihan,
    required KontrakModel kontrak,
    required String namaAdmin,
  }) async {
    final safeNomor = (pembayaran.nomorKuitansi ?? 'kwt_${pembayaran.id}')
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final filename = 'kuitansi_$safeNomor.pdf';

    try {
      final existingPath = pembayaran.fileKuitansiPath?.trim() ?? '';
      if (existingPath.isNotEmpty) {
        try {
          final existingBytes = await _adminService.downloadPrivateBytes(
            existingPath,
          );
          if (existingBytes.isNotEmpty) {
            return (bytes: existingBytes, filename: filename, error: null);
          }
        } catch (_) {
          // Jika berkas lama gagal diunduh, lanjut membuat ulang kuitansi PDF
        }
      }

      final pdfBytes = await _pdfGenerator.buildKuitansiPdf(
        pembayaran: pembayaran,
        tagihan: tagihan,
        kontrak: kontrak,
        namaAdmin: namaAdmin,
      );
      await _adminService.simpanKuitansiPdf(
        pembayaran.id,
        tenantUserId: kontrak.userId,
        bytes: pdfBytes,
        nomorKuitansi: pembayaran.nomorKuitansi ?? 'kwt_${pembayaran.id}',
      );
      await _safeFetchAll();

      return (bytes: pdfBytes, filename: filename, error: null);
    } catch (e) {
      return (bytes: null, filename: null, error: _cleanErrorMessage(e));
    }
  }

  // Mengunduh foto identitas secara aman; kegagalan 1 foto tidak menggagalkan pembuatan PDF RT
  Future<Uint8List?> _safeDownloadImage(String? path) async {
    final cleanPath = path?.trim() ?? '';
    if (cleanPath.isEmpty) return null;
    try {
      return await _adminService.downloadPrivateBytes(cleanPath);
    } catch (_) {
      return null;
    }
  }

  // Menyegarkan state penghuni tanpa menggagalkan hasil utama operasi dokumen
  Future<void> _safeFetchAll() async {
    try {
      await fetchAll();
    } catch (_) {}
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
