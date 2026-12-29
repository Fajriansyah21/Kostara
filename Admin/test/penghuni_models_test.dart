import 'package:flutter_test/flutter_test.dart';
import 'package:kostara_admin/models/tagihan_model.dart';
import 'package:kostara_admin/models/verifikasi_model.dart';

void main() {
  group('VerifikasiModel', () {
    test('membentuk URL privat dari path foto ketika URL tidak tersedia', () {
      final model = VerifikasiModel.fromJson({
        'id': 8,
        'foto_ktp_path': 'verifikasi/ktp/ktp-8.jpg',
        'foto_kk_path': 'verifikasi/kk/kk-8.jpg',
        'foto_wajah_path': 'verifikasi/wajah/wajah-8.jpg',
      });

      expect(model.fotoKtpUrl, '/api/files/private/ktp/ktp-8.jpg');
      expect(model.fotoKkUrl, '/api/files/private/kk/kk-8.jpg');
      expect(model.fotoWajahUrl, '/api/files/private/wajah/wajah-8.jpg');
    });
  });

  group('TagihanModel', () {
    test('mem-parsing pembayaran bersarang dan sisa pembayaran', () {
      final model = TagihanModel.fromJson({
        'id': 21,
        'nominal': '1500000',
        'total_dibayar': '500000',
        'total_menunggu_konfirmasi': '250000',
        'sisa_pembayaran': '750000',
        'pembayaran': [
          {
            'id': 3,
            'tagihan_id': 21,
            'nominal_bayar': '250000',
            'status_konfirmasi': 'menunggu',
          },
        ],
      });

      expect(model.pembayaran, hasLength(1));
      expect(model.pembayaran.single.id, 3);
      expect(model.pembayaran.single.nominalBayar, 250000);
      expect(model.sisaPembayaran, 750000);
    });
  });
}
