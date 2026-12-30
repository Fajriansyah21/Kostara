import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final String? label;

  const StatusBadge({super.key, required this.status, this.label});

  ({Color bg, Color fg, Color border}) _paletteFor(String value) {
    switch (value.toLowerCase()) {
      case 'terisi':
      case 'aktif':
        return (
          bg: KostaraColors.deepOcean,
          fg: KostaraColors.warmIvory,
          border: Colors.transparent,
        );
      case 'kosong':
        return (
          bg: KostaraColors.dustyBlue.withValues(alpha: 0.18),
          fg: KostaraColors.deepOcean,
          border: KostaraColors.dustyBlue.withValues(alpha: 0.4),
        );
      case 'disetujui':
      case 'lunas':
      case 'selesai':
      case 'pemasukan':
        return (
          bg: KostaraColors.success.withValues(alpha: 0.14),
          fg: KostaraColors.success,
          border: KostaraColors.success.withValues(alpha: 0.35),
        );
      case 'dipesan':
      case 'menunggu':
      case 'menunggu_bayar':
      case 'menunggu_konfirmasi':
      case 'belum_bayar':
      case 'cicil':
      case 'diproses':
      case 'perbaikan':
        return (
          bg: KostaraColors.sandyBeige.withValues(alpha: 0.6),
          fg: KostaraColors.onSurfaceDeep,
          border: KostaraColors.warning.withValues(alpha: 0.35),
        );
      case 'ditolak':
      case 'menunggak':
      case 'terlambat':
      case 'dibatalkan':
      case 'pengeluaran':
        return (
          bg: KostaraColors.error.withValues(alpha: 0.12),
          fg: KostaraColors.error,
          border: KostaraColors.error.withValues(alpha: 0.32),
        );
      default:
        return (
          bg: KostaraColors.surfaceMuted,
          fg: KostaraColors.onSurfaceMuted,
          border: KostaraColors.softTaupe.withValues(alpha: 0.5),
        );
    }
  }

  String _formatLabel(String raw) {
    final cleaned = raw.trim().replaceAll('_', ' ');
    if (cleaned.isEmpty) {
      return '-';
    }
    return cleaned
        .split(' ')
        .where((word) => word.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final colors = _paletteFor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(KostaraRadius.full),
        border: colors.border == Colors.transparent
            ? null
            : Border.all(color: colors.border),
      ),
      child: Text(
        label ?? _formatLabel(status),
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: colors.fg, fontWeight: FontWeight.w600),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
