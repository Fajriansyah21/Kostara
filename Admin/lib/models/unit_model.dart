import '../core/api_config.dart';
import '../core/format_helper.dart';

class FotoUnitModel {
  final int id;
  final int unitId;
  final String filePath;
  final String fileUrl;
  final String? keterangan;

  FotoUnitModel({
    required this.id,
    required this.unitId,
    required this.filePath,
    required this.fileUrl,
    this.keterangan,
  });

  factory FotoUnitModel.fromJson(Map<String, dynamic> json) {
    return FotoUnitModel(
      id: FormatHelper.toIntSafe(json['id']),
      unitId: FormatHelper.toIntSafe(json['unit_id']),
      filePath: json['file_path']?.toString() ?? '',
      fileUrl: json['file_url']?.toString() ?? '',
      keterangan: json['keterangan']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'unit_id': unitId,
      'file_path': filePath,
      'file_url': fileUrl,
      'keterangan': keterangan,
    };
  }
}

class UnitModel {
  final int id;
  final String kodeUnit;
  final String namaUnit;
  final double hargaSewa;
  final String fasilitas;
  final String? deskripsi;
  final String status;
  final List<FotoUnitModel> fotos;

  UnitModel({
    required this.id,
    required this.kodeUnit,
    required this.namaUnit,
    required this.hargaSewa,
    required this.fasilitas,
    this.deskripsi,
    required this.status,
    this.fotos = const [],
  });

  factory UnitModel.fromJson(Map<String, dynamic> json) {
    return UnitModel(
      id: FormatHelper.toIntSafe(json['id']),
      kodeUnit: json['kode_unit']?.toString() ?? '',
      namaUnit: json['nama_unit']?.toString() ?? '',
      hargaSewa: FormatHelper.toDoubleSafe(json['harga_sewa']),
      fasilitas: json['fasilitas']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString(),
      status: json['status']?.toString() ?? 'kosong',
      fotos: (json['fotos'] as List<dynamic>?)
          ?.map((e) => FotoUnitModel.fromJson(e as Map<String, dynamic>))
          .toList() ?? [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'kode_unit': kodeUnit,
      'nama_unit': namaUnit,
      'harga_sewa': hargaSewa,
      'fasilitas': fasilitas,
      'deskripsi': deskripsi,
      'status': status,
      'fotos': fotos.map((e) => e.toJson()).toList(),
    };
  }

  String? get coverUrl {
    if (fotos.isEmpty) return null;
    return ApiConfig.resolveUrl(fotos.first.fileUrl);
  }

  bool get tersedia => status == 'kosong';
}
