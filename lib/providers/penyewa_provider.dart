import 'package:flutter/foundation.dart';

import '../models/komplain_model.dart';
import '../models/kontrak_model.dart';
import '../models/pengumuman_model.dart';
import '../models/tagihan_model.dart';
import '../models/unit_model.dart';
import '../models/verifikasi_model.dart';
import '../services/penyewa_service.dart';

// Provider state sisi penyewa untuk katalog, verifikasi, kontrak, tagihan, komplain, dan pengumuman
class PenyewaProvider extends ChangeNotifier {
  List<UnitModel> _katalogUnits;
  VerifikasiModel? _verifikasiSaya;
  List<KontrakModel> _kontrakSaya;
  List<TagihanModel> _tagihanSaya;
  List<KomplainModel> _komplainSaya;
  List<PengumumanModel> _pengumumanList;
  bool _isLoading;
  bool _isSubmitting;
  String? _errorMessage;

  final PenyewaService _service;

  PenyewaProvider({PenyewaService? service})
    : _service = service ?? PenyewaService(),
      _katalogUnits = [],
      _verifikasiSaya = null,
      _kontrakSaya = [],
      _tagihanSaya = [],
      _komplainSaya = [],
      _pengumumanList = [],
      _isLoading = false,
      _isSubmitting = false,
      _errorMessage = null;

  // Mengisi state awal khusus pengujian tanpa menyentuh Supabase
  @visibleForTesting
  factory PenyewaProvider.seed({
    List<UnitModel> katalogUnits = const [],
    VerifikasiModel? verifikasiSaya,
    List<KontrakModel> kontrakSaya = const [],
    List<TagihanModel> tagihanSaya = const [],
    List<KomplainModel> komplainSaya = const [],
    List<PengumumanModel> pengumumanList = const [],
    bool isLoading = false,
    bool isSubmitting = false,
    String? errorMessage,
    PenyewaService? service,
  }) {
    // Menyalin fixture ke state provider untuk pengujian getter secara terisolasi
    final provider = PenyewaProvider(service: service);
    provider._katalogUnits = katalogUnits;
    provider._verifikasiSaya = verifikasiSaya;
    provider._kontrakSaya = kontrakSaya;
    provider._tagihanSaya = tagihanSaya;
    provider._komplainSaya = komplainSaya;
    provider._pengumumanList = pengumumanList;
    provider._isLoading = isLoading;
    provider._isSubmitting = isSubmitting;
    provider._errorMessage = errorMessage;
    return provider;
  }

  List<UnitModel> get katalogUnits => _katalogUnits;
  VerifikasiModel? get verifikasiSaya => _verifikasiSaya;
  List<KontrakModel> get kontrakSaya => _kontrakSaya;
  List<TagihanModel> get tagihanSaya => _tagihanSaya;
  List<KomplainModel> get komplainSaya => _komplainSaya;
  List<PengumumanModel> get pengumumanList => _pengumumanList;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  // Mengambil kontrak yang masih berjalan, termasuk kontrak yang sudah menunggak
  List<KontrakModel> get kontrakAktif => _kontrakSaya
      .where(
        (item) =>
            item.statusKontrak == 'aktif' || item.statusKontrak == 'menunggak',
      )
      .toList();

  // Mengambil kontrak yang masih menunggu pembayaran awal penyewa
  List<KontrakModel> get kontrakMenunggu => _kontrakSaya
      .where((item) => item.statusKontrak == 'menunggu_bayar')
      .toList();

  // Menghitung tagihan yang belum dibayar atau sudah melewati jatuh tempo
  int get jumlahTagihanBelumBayar => _tagihanSaya
      .where(
        (item) =>
            item.statusTagihan == 'belum_bayar' ||
            item.statusTagihan == 'terlambat',
      )
      .length;

  // Menandai penyewa yang identitasnya sudah disetujui admin
  bool get sudahTerverifikasi =>
      _verifikasiSaya?.statusVerifikasi == 'disetujui';

  // Mengizinkan pengajuan kontrak saat pengajuan verifikasi sedang ditinjau atau sudah disetujui
  bool get bisaAjukanKontrak =>
      _verifikasiSaya?.statusVerifikasi == 'menunggu' ||
      _verifikasiSaya?.statusVerifikasi == 'disetujui';

  // Mengambil seluruh tagihan yang terkait dengan satu kontrak
  List<TagihanModel> tagihanByKontrak(int kontrakId) =>
      _tagihanSaya.where((item) => item.kontrakId == kontrakId).toList();

  // Memuat seluruh data utama penyewa secara paralel
  Future<void> fetchAll() async {
    _startLoading();
    try {
      final results = await Future.wait([
        _service.getKatalogUnits(),
        _service.getVerifikasiSaya(),
        _service.getKontrakSaya(),
        _service.getPengumuman(),
      ]);
      _katalogUnits = results[0] as List<UnitModel>;
      _verifikasiSaya = results[1] as VerifikasiModel?;
      _kontrakSaya = results[2] as List<KontrakModel>;
      _pengumumanList = results[3] as List<PengumumanModel>;
      _tagihanSaya = await _service.getTagihanSaya(
        kontrakIds: _kontrakSaya.map((item) => item.id).toList(),
      );
      _komplainSaya = await _service.getKomplainSaya();
    } catch (error) {
      _errorMessage = _cleanError(error);
    } finally {
      _stopLoading();
    }
  }

  // Memuat katalog unit sesuai filter status yang dipilih penyewa
  Future<void> fetchKatalog({String? status = 'kosong'}) async {
    _startLoading();
    try {
      _katalogUnits = await _service.getKatalogUnits(status: status);
    } catch (error) {
      _errorMessage = _cleanError(error);
    } finally {
      _stopLoading();
    }
  }

  // Memuat ulang data verifikasi penyewa dari layanan Supabase
  Future<void> fetchVerifikasi() async {
    _startLoading();
    try {
      _verifikasiSaya = await _service.getVerifikasiSaya();
    } catch (error) {
      _errorMessage = _cleanError(error);
    } finally {
      _stopLoading();
    }
  }

  // Memuat ulang daftar kontrak milik penyewa
  Future<void> fetchKontrak() async {
    _startLoading();
    try {
      _kontrakSaya = await _service.getKontrakSaya();
    } catch (error) {
      _errorMessage = _cleanError(error);
    } finally {
      _stopLoading();
    }
  }

  // Memuat ulang tagihan yang terkait dengan kontrak penyewa
  Future<void> fetchTagihan() async {
    _startLoading();
    try {
      _tagihanSaya = await _service.getTagihanSaya(
        kontrakIds: _kontrakSaya.map((item) => item.id).toList(),
      );
    } catch (error) {
      _errorMessage = _cleanError(error);
    } finally {
      _stopLoading();
    }
  }

  // Memuat ulang laporan kerusakan milik penyewa
  Future<void> fetchKomplain() async {
    _startLoading();
    try {
      _komplainSaya = await _service.getKomplainSaya();
    } catch (error) {
      _errorMessage = _cleanError(error);
    } finally {
      _stopLoading();
    }
  }

  // Memuat ulang papan pengumuman untuk penyewa
  Future<void> fetchPengumuman() async {
    _startLoading();
    try {
      _pengumumanList = await _service.getPengumuman();
    } catch (error) {
      _errorMessage = _cleanError(error);
    } finally {
      _stopLoading();
    }
  }

  // Mengirim verifikasi lalu menyegarkan state verifikasi penyewa
  Future<String?> submitVerifikasi({
    required String nik,
    required String pekerjaan,
    required String noWaDarurat,
    Uint8List? ktpBytes,
    String? ktpFilename,
    Uint8List? kkBytes,
    String? kkFilename,
    Uint8List? wajahBytes,
    String? wajahFilename,
  }) async {
    _startSubmitting();
    try {
      _verifikasiSaya = await _service.submitVerifikasi(
        nik: nik,
        pekerjaan: pekerjaan,
        noWaDarurat: noWaDarurat,
        ktpBytes: ktpBytes,
        ktpFilename: ktpFilename,
        kkBytes: kkBytes,
        kkFilename: kkFilename,
        wajahBytes: wajahBytes,
        wajahFilename: wajahFilename,
        existing: _verifikasiSaya,
      );
      return null;
    } catch (error) {
      return _setError(error);
    } finally {
      _stopSubmitting();
    }
  }

  // Menjalankan pengajuan kontrak melalui RPC dan menyegarkan state lokal
  Future<String?> ajukanKontrak({
    required int unitId,
    required DateTime tanggalMulai,
    required int durasiBulan,
    required String skemaBayar,
    int jumlahCicilan = 2,
  }) async {
    _startSubmitting();
    try {
      await _service.ajukanKontrak(
        unitId: unitId,
        tanggalMulai: tanggalMulai,
        durasiBulan: durasiBulan,
        skemaBayar: skemaBayar,
        jumlahCicilan: jumlahCicilan,
      );
      await fetchKontrak();
      return null;
    } catch (error) {
      return _setError(error);
    } finally {
      _stopSubmitting();
    }
  }

  // Mengirim pembayaran melalui service lalu memuat ulang daftar tagihan
  Future<String?> kirimPembayaran({
    required int tagihanId,
    required String metodeBayar,
    required double nominalBayar,
    Uint8List? buktiBytes,
    String? buktiFilename,
  }) async {
    _startSubmitting();
    try {
      await _service.kirimPembayaran(
        tagihanId: tagihanId,
        metodeBayar: metodeBayar,
        nominalBayar: nominalBayar,
        buktiBytes: buktiBytes,
        buktiFilename: buktiFilename,
      );
      await fetchTagihan();
      return null;
    } catch (error) {
      return _setError(error);
    } finally {
      _stopSubmitting();
    }
  }

  // Mengirim komplain melalui service lalu memuat ulang daftar laporan
  Future<String?> kirimKomplain({
    required int kontrakId,
    required String judul,
    required String deskripsi,
    Uint8List? fotoBytes,
    String? fotoFilename,
  }) async {
    _startSubmitting();
    try {
      await _service.kirimKomplain(
        kontrakId: kontrakId,
        judul: judul,
        deskripsi: deskripsi,
        fotoBytes: fotoBytes,
        fotoFilename: fotoFilename,
      );
      await fetchKomplain();
      return null;
    } catch (error) {
      return _setError(error);
    } finally {
      _stopSubmitting();
    }
  }

  // Memperbarui profil melalui service dengan status submitting terpisah
  Future<String?> updateProfil({
    required String namaLengkap,
    required String noHp,
  }) async {
    _startSubmitting();
    try {
      await _service.updateProfil(namaLengkap: namaLengkap, noHp: noHp);
      return null;
    } catch (error) {
      return _setError(error);
    } finally {
      _stopSubmitting();
    }
  }

  // Mengambil bytes dokumen privat tanpa memakai dart:io File
  Future<Uint8List> fetchPrivateBytes(String path) =>
      _service.downloadPrivateBytes(path);

  // Membuat signed URL sementara untuk dokumen privat milik penyewa
  Future<String> createPrivateSignedUrl(String path, {int expiresIn = 300}) =>
      _service.createPrivateSignedUrl(path, expiresIn: expiresIn);

  // Mengosongkan seluruh state saat penyewa keluar dari sesi
  void clear() {
    _katalogUnits = [];
    _verifikasiSaya = null;
    _kontrakSaya = [];
    _tagihanSaya = [];
    _komplainSaya = [];
    _pengumumanList = [];
    _isLoading = false;
    _isSubmitting = false;
    _errorMessage = null;
    notifyListeners();
  }

  void _startLoading() {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
  }

  void _stopLoading() {
    _isLoading = false;
    notifyListeners();
  }

  void _startSubmitting() {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
  }

  void _stopSubmitting() {
    _isSubmitting = false;
    notifyListeners();
  }

  String _setError(Object error) {
    final message = _cleanError(error);
    _errorMessage = message;
    return message;
  }

  String _cleanError(Object error) {
    if (error is AppServiceException) return error.message;
    return 'Terjadi kendala saat memproses data penyewa. Silakan coba lagi.';
  }
}
