import 'package:flutter_test/flutter_test.dart';
import 'package:kostara_admin/models/komplain_model.dart';
import 'package:kostara_admin/models/pengumuman_model.dart';

void main() {
  group('KomplainModel', () {
    test('mem-parsing relasi dan membentuk URL foto privat fallback', () {
      final model = KomplainModel.fromJson({
        'id': 12,
        'kontrak_id': 8,
        'judul': 'Keran bocor',
        'deskripsi': 'Keran dapur menetes.',
        'foto_kerusakan_path': r'kerusakan\foto-1.jpg',
        'foto_kerusakan_url': null,
        'status': 'menunggu',
        'catatan_admin': null,
        'created_at': '2026-01-10T08:00:00Z',
        'updated_at': '2026-01-10T08:00:00Z',
        'kontrak': {
          'unit': {'kode_unit': 'A-01', 'nama_unit': 'Unit Melati'},
          'user': {'nama_lengkap': 'Sari'},
        },
      });

      expect(model.id, 12);
      expect(model.kontrakId, 8);
      expect(model.fotoKerusakanUrl, '/api/files/private/kerusakan/foto-1.jpg');
      expect(model.kodeUnit, 'A-01');
      expect(model.namaUnit, 'Unit Melati');
      expect(model.namaPenyewa, 'Sari');
      expect(model.bisaDiproses, isTrue);
      expect(model.bisaDiselesaikan, isFalse);
      expect(model.nextStatus, 'diproses');
    });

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
    test('mem-parsing data dan relasi pembuat', () {
      final model = PengumumanModel.fromJson({
        'id': 5,
        'judul': 'Jadwal pemeliharaan',
        'isi': 'Air dimatikan pukul 10.00.',
        'created_by': 3,
        'created_at': '2026-01-10T08:00:00Z',
        'updated_at': '2026-01-11T09:30:00Z',
        'creator': {'id': 3, 'nama_lengkap': 'Admin Kostara'},
      });

      expect(model.id, 5);
      expect(model.judul, 'Jadwal pemeliharaan');
      expect(model.isi, 'Air dimatikan pukul 10.00.');
      expect(model.createdBy, 3);
      expect(model.creatorName, 'Admin Kostara');
      expect(model.createdAt, '2026-01-10T08:00:00Z');
      expect(model.updatedAt, '2026-01-11T09:30:00Z');
    });
  });
}
