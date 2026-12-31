import '../core/format_helper.dart';

class PembayaranModel {
  final int id;
  final int tagihanId;
  final String metodeBayar;
  final double nominalBayar;
  final String buktiTransferPath;
  final String? buktiTransferUrlRaw;
  final String statusKonfirmasi;
  final String? nomorKuitansi;
  final String? fileKuitansiPath;
  final String? kuitansiUrlRaw;
  final DateTime? tanggalBayar;
  final DateTime? confirmedAt;

  const PembayaranModel({
    required this.id,
    required this.tagihanId,
    required this.metodeBayar,
    required this.nominalBayar,
    required this.buktiTransferPath,
    this.buktiTransferUrlRaw,
    required this.statusKonfirmasi,
    this.nomorKuitansi,
    this.fileKuitansiPath,
    this.kuitansiUrlRaw,
    this.tanggalBayar,
    this.confirmedAt,
  });

  factory PembayaranModel.fromJson(Map<String, dynamic> json) {
    return PembayaranModel(
      id: FormatHelper.toIntSafe(json['id']),
      tagihanId: FormatHelper.toIntSafe(json['tagihan_id']),
      metodeBayar: json['metode_bayar']?.toString() ?? '',
      nominalBayar: FormatHelper.toDoubleSafe(json['nominal_bayar']),
      buktiTransferPath: json['bukti_transfer_path']?.toString() ?? '',
      buktiTransferUrlRaw: json['bukti_transfer_url']?.toString(),
      statusKonfirmasi: json['status_konfirmasi']?.toString() ?? '',
      nomorKuitansi: json['nomor_kuitansi']?.toString(),
      fileKuitansiPath: json['file_kuitansi_path']?.toString(),
      kuitansiUrlRaw: json['kuitansi_url']?.toString(),
      tanggalBayar: _parseDateTime(json['tanggal_bayar']),
      confirmedAt: _parseDateTime(json['confirmed_at']),
    );
  }

  static DateTime? _parseDateTime(dynamic value) =>
      value == null ? null : DateTime.tryParse(value.toString());

  static String _fileName(String path) => path.split('/').last;

  String? get buktiTransferUrl {
    if (buktiTransferUrlRaw != null && buktiTransferUrlRaw!.isNotEmpty) {
      return buktiTransferUrlRaw;
    }
    if (buktiTransferPath.isEmpty) return null;
    return '/api/files/private/bukti_bayar/${_fileName(buktiTransferPath)}';
  }

  String? get kuitansiUrl {
    if (kuitansiUrlRaw != null && kuitansiUrlRaw!.isNotEmpty) {
      return kuitansiUrlRaw;
    }
    if (statusKonfirmasi == 'disetujui') return '/api/pembayaran/$id/kuitansi';
    return null;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'tagihan_id': tagihanId,
    'metode_bayar': metodeBayar,
    'nominal_bayar': nominalBayar,
    'bukti_transfer_path': buktiTransferPath,
    'bukti_transfer_url': buktiTransferUrlRaw,
    'status_konfirmasi': statusKonfirmasi,
    'nomor_kuitansi': nomorKuitansi,
    'file_kuitansi_path': fileKuitansiPath,
    'kuitansi_url': kuitansiUrlRaw,
    'tanggal_bayar': tanggalBayar?.toIso8601String(),
    'confirmed_at': confirmedAt?.toIso8601String(),
  };
}
