import 'package:flutter_test/flutter_test.dart';
import 'package:kostara_admin/models/komplain_model.dart';
import 'package:kostara_admin/models/pengumuman_model.dart';

void main() {
  group('KomplainModel', () {
    // Pengujian relasi PostgREST kontrak_sewa/users/unit_kontrakan dan path bucket dokumen-privat
    test(
      'mem-parsing relasi PostgREST dan menyimpan path dokumen-privat apa adanya',
      () {
        const tenantUuid = '550e8400-e29b-41d4-a716-446655440010';
        final storagePath = 'kerusakan/$tenantUuid/foto_1735600000.jpg';
        final model = KomplainModel.fromJson({
          'id': 12,
          'kontrak_id': 8,
          'judul': 'Keran bocor',
          'deskripsi': 'Keran dapur menetes.',
          'foto_kerusakan_path': storagePath,
          'status': 'menunggu',
          'catatan_admin': null,
          'created_at': '2026-01-10T08:00:00Z',
          'updated_at': '2026-01-10T08:00:00Z',
          'kontrak_sewa': {
            'id': 8,
            'unit_kontrakan': {'kode_unit': 'A-01', 'nama_unit': 'Unit Melati'},
            'users': {'nama_lengkap': 'Sari'},
          },
        });

        expect(model.id, 12);
        expect(model.kontrakId, 8);
        expect(model.fotoKerusakanPath, storagePath);
        expect(model.fotoKerusakanUrl, storagePath);
        expect(model.kodeUnit, 'A-01');
        expect(model.namaUnit, 'Unit Melati');
        expect(model.namaPenyewa, 'Sari');
        expect(model.bisaDiproses, isTrue);
        expect(model.bisaDiselesaikan, isFalse);
        expect(model.nextStatus, 'diproses');
      },
    );

    // Pengujian urutan wajib status laporan kerusakan: menunggu -> diproses -> selesai
    test('nextStatus mengikuti urutan wajib dan berhenti setelah selesai', () {
      final diproses = KomplainModel.fromJson({
        'id': 1,
        'kontrak_id': 2,
        'judul': 'Lampu mati',
        'deskripsi': 'Lampu kamar tidak menyala.',
        'status': 'diproses',
      });
      final selesai = KomplainModel.fromJson({
        'id': 1,
        'kontrak_id': 2,
        'judul': 'Lampu mati',
        'deskripsi': 'Lampu kamar tidak menyala.',
        'status': 'selesai',
      });

      expect(diproses.bisaDiproses, isFalse);
      expect(diproses.bisaDiselesaikan, isTrue);
      expect(diproses.nextStatus, 'selesai');
      expect(selesai.bisaDiproses, isFalse);
      expect(selesai.bisaDiselesaikan, isFalse);
      expect(selesai.nextStatus, isNull);
    });
  });

  group('PengumumanModel', () {
    // Pengujian UUID String pada created_by dan dukungan relasi 'creator' maupun fallback 'users'
    test('mem-parsing UUID created_by dan relasi pembuat', () {
      const adminUuid = '88888888-2222-3333-4444-555555555555';
      final model = PengumumanModel.fromJson({
        'id': 5,
        'judul': 'Jadwal pemeliharaan',
        'isi': 'Air dimatikan pukul 10.00.',
        'created_by': adminUuid,
        'created_at': '2026-01-10T08:00:00Z',
        'updated_at': '2026-01-11T09:30:00Z',
        'creator': {'id': adminUuid, 'nama_lengkap': 'Admin Kostara'},
      });

      expect(model.id, 5);
      expect(model.judul, 'Jadwal pemeliharaan');
      expect(model.isi, 'Air dimatikan pukul 10.00.');
      expect(model.createdBy, adminUuid);
      expect(model.creatorName, 'Admin Kostara');

      final fallbackUsers = PengumumanModel.fromJson({
        'id': 6,
        'judul': 'Info kebersihan',
        'isi': 'Kerja bakti Minggu pagi.',
        'created_by': adminUuid,
        'users': {'id': adminUuid, 'nama_lengkap': 'Pemilik Kostara'},
      });
      expect(fallbackUsers.creatorName, 'Pemilik Kostara');
    });
  });
}
