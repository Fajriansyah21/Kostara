import 'package:flutter_test/flutter_test.dart';
import 'package:kostara_admin/models/kontrak_model.dart';
import 'package:kostara_admin/models/tagihan_model.dart';
import 'package:kostara_admin/models/verifikasi_model.dart';
import 'package:kostara_admin/providers/penyewa_provider.dart';
import 'package:kostara_admin/services/penyewa_service.dart';

void main() {
  // Memastikan getter status kontrak aktif dan menunggu mengikuti aturan bisnis penyewa
  test(
    'getter kontrak aktif dan kontrak menunggu memfilter status dengan benar',
    () {
      final provider = PenyewaProvider.seed(
        kontrakSaya: [
          _kontrak(1, 'aktif'),
          _kontrak(2, 'menunggak'),
          _kontrak(3, 'menunggu_bayar'),
          _kontrak(4, 'selesai'),
        ],
      );

      expect(provider.kontrakAktif.map((item) => item.id), [1, 2]);
      expect(provider.kontrakMenunggu.map((item) => item.id), [3]);
    },
  );

  // Memastikan jumlah tagihan yang belum lunas hanya menghitung status belum_bayar dan terlambat
  test(
    'jumlahTagihanBelumBayar menghitung tagihan belum bayar dan terlambat',
    () {
      final provider = PenyewaProvider.seed(
        tagihanSaya: [
          _tagihan(1, 10, 'belum_bayar'),
          _tagihan(2, 10, 'terlambat'),
          _tagihan(3, 11, 'menunggu_konfirmasi'),
          _tagihan(4, 11, 'lunas'),
        ],
      );

      expect(provider.jumlahTagihanBelumBayar, 2);
      expect(provider.tagihanByKontrak(10).map((item) => item.id), [1, 2]);
    },
  );

  // Memastikan status verifikasi menentukan izin pengajuan kontrak penyewa
  test(
    'bisaAjukanKontrak hanya aktif saat verifikasi menunggu atau disetujui',
    () {
      expect(
        PenyewaProvider.seed(verifikasiSaya: _verifikasi('menunggu'))
            .bisaAjukanKontrak,
        isTrue,
      );
      expect(
        PenyewaProvider.seed(verifikasiSaya: _verifikasi('belum_lengkap'))
            .bisaAjukanKontrak,
        isFalse,
      );

      final disetujui = PenyewaProvider.seed(
        verifikasiSaya: _verifikasi('disetujui'),
      );
      expect(disetujui.sudahTerverifikasi, isTrue);
      expect(disetujui.bisaAjukanKontrak, isTrue);
    },
  );

  // Memastikan nama file unggahan aman untuk path storage dua level
  test('normalisasi nama file upload menghapus karakter berbahaya', () {
    expect(
      PenyewaService.sanitizeUploadFileName(r'C:\foto\KTP Saya (1).jpg'),
      'KTP_Saya__1_.jpg',
    );
    expect(PenyewaService.sanitizeUploadFileName('   '), 'berkas.jpg');
  });
}

// Membuat fixture verifikasi minimal untuk pengujian izin pengajuan kontrak
VerifikasiModel _verifikasi(String status) => VerifikasiModel(
  id: 1,
  userId: 'tenant-1',
  nik: '3201010101990001',
  pekerjaan: 'Karyawan',
  noWaDarurat: '081234567890',
  fotoKtpPath: 'ktp/tenant-1/1_ktp.jpg',
  fotoKkPath: 'kk/tenant-1/1_kk.jpg',
  fotoWajahPath: 'wajah/tenant-1/1_wajah.jpg',
  statusVerifikasi: status,
);

// Membuat fixture kontrak minimal untuk pengujian getter provider
KontrakModel _kontrak(int id, String status) => KontrakModel(
  id: id,
  userId: 'tenant-1',
  unitId: id,
  tanggalMulai: '2027-01-01',
  tanggalSelesai: '2027-12-31',
  hargaKesepakatan: 1000000,
  skemaBayar: 'bulanan',
  statusKontrak: status,
);

// Membuat fixture tagihan minimal untuk pengujian kalkulasi provider
TagihanModel _tagihan(int id, int kontrakId, String status) => TagihanModel(
  id: id,
  kontrakId: kontrakId,
  jenisTagihan: 'sewa',
  periode: '2027-01',
  nominal: 1000000,
  statusTagihan: status,
  totalDibayar: 0,
  totalMenungguKonfirmasi: 0,
  sisaPembayaran: 1000000,
  namaPenyewa: 'Penyewa Uji',
  noHpPenyewa: '081234567890',
  kodeUnit: 'A-01',
);
