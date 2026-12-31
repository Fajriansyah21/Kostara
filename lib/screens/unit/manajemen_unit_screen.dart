import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/format_helper.dart';
import '../../models/unit_model.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/unit_provider.dart';
import '../../widgets/kostara_ui.dart';
import 'form_unit_screen.dart';

class ManajemenUnitScreen extends StatefulWidget {
  final double bottomInset;

  const ManajemenUnitScreen({super.key, this.bottomInset = 108});

  @override
  State<ManajemenUnitScreen> createState() => _ManajemenUnitScreenState();
}

class _ManajemenUnitScreenState extends State<ManajemenUnitScreen> {
  late final UnitProvider _unitProvider;
  late final DashboardProvider _dashboardProvider;

  String? _filterStatus;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _unitProvider = context.read<UnitProvider>();
    _dashboardProvider = context.read<DashboardProvider>();
    _load();
  }

  // Memuat ulang daftar unit dari Supabase sekaligus sinkronisasi state provider
  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await _unitProvider.fetchUnits();
      if (_unitProvider.errorMessage != null) {
        _errorMessage = _unitProvider.errorMessage;
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Menyegarkan ringkasan dashboard secara aman tanpa menggagalkan aksi unit jika dashboard belum dimigrasi
  void _safeRefreshDashboard() {
    try {
      _dashboardProvider.fetchDashboard();
    } catch (_) {
      // Mengabaikan kegagalan refresh dashboard sementara tahap migrasi dashboard belum selesai
    }
  }

  List<UnitModel> get _units => _unitProvider.filteredUnits;
  int _count(String? status) => _unitProvider.countByStatus(status);

  // Memperbarui filter status baik di state lokal maupun di UnitProvider
  void _setFilter(String? status) {
    _unitProvider.setFilter(status);
    setState(() => _filterStatus = status);
  }

  // Membuka formulir tambah unit baru lalu menyegarkan daftar jika berhasil disimpan
  Future<void> _addUnit() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const FormUnitScreen()),
    );
    if (result == true) {
      _load();
      _safeRefreshDashboard();
    }
  }

  // Membuka formulir ubah unit dan kelola foto lalu menyegarkan daftar jika ada perubahan
  Future<void> _editUnit(UnitModel unit) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => FormUnitScreen(unit: unit)),
    );
    if (result == true) {
      _load();
      _safeRefreshDashboard();
    }
  }

  // Menampilkan dialog konfirmasi dan menghapus unit melalui UnitProvider berbasis Supabase
  Future<void> _deleteUnit(UnitModel unit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Unit'),
        content: Text('Hapus unit ${unit.namaUnit}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: KostaraColors.error),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      final error = await _unitProvider.deleteUnit(unit.id);
      if (error == null) {
        _load();
        _safeRefreshDashboard();
      } else {
        _showErrorSnackBar(error);
      }
    } catch (e) {
      _showErrorSnackBar(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Menampilkan pesan kesalahan penghapusan unit yang ramah berbahasa Indonesia
  void _showErrorSnackBar(String error) {
    String message = error;
    if (error.contains('409') || error.contains('23503')) {
      message =
          'Unit tidak dapat dihapus karena masih memiliki riwayat kontrak.';
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _buildFilterPills() {
    final items = <({String label, String? status})>[
      (label: 'Semua', status: null),
      (label: 'Terisi', status: 'terisi'),
      (label: 'Kosong', status: 'kosong'),
      (label: 'Dipesan', status: 'dipesan'),
      (label: 'Perbaikan', status: 'perbaikan'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items.map((item) {
          final active = _filterStatus == item.status;
          return Padding(
            padding: const EdgeInsets.only(right: KostaraSpacing.sm),
            child: ChoiceChip(
              label: Text('${item.label} (${_count(item.status)})'),
              selected: active,
              onSelected: (_) => _setFilter(item.status),
              selectedColor: KostaraColors.deepOcean,
              labelStyle: TextStyle(
                color: active
                    ? KostaraColors.warmIvory
                    : KostaraColors.onSurfaceMuted,
                fontWeight: FontWeight.w600,
              ),
              shape: const StadiumBorder(),
              side: BorderSide(
                color: active
                    ? KostaraColors.deepOcean
                    : KostaraColors.softTaupe.withValues(alpha: 0.6),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildThumbnail(UnitModel unit) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(KostaraRadius.md),
      child: Stack(
        fit: StackFit.expand,
        children: [
          unit.coverUrl != null
              ? Image.network(
                  unit.coverUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _thumbnailPlaceholder(),
                )
              : _thumbnailPlaceholder(),
          Positioned(
            top: KostaraSpacing.sm,
            right: KostaraSpacing.sm,
            child: StatusBadge(status: unit.status),
          ),
          Positioned(
            top: KostaraSpacing.sm,
            left: KostaraSpacing.sm,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: KostaraColors.onSurfaceDeep.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(KostaraRadius.full),
              ),
              child: Text(
                '${unit.fotos.length} foto',
                style: KostaraTextStyles.mono(
                  fontSize: 10,
                  color: KostaraColors.warmIvory,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _thumbnailPlaceholder() {
    return Container(
      color: KostaraColors.surfaceMuted,
      child: const Icon(Icons.home_outlined, color: KostaraColors.onSurfaceMuted),
    );
  }

  Widget _buildCard(UnitModel unit) {
    return BentoCard(
      tone: BentoTone.light,
      radius: 22,
      onTap: () => _editUnit(unit),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildThumbnail(unit),
          const SizedBox(height: KostaraSpacing.lg),
          Text(
            unit.kodeUnit,
            style: KostaraTextStyles.mono(
              fontSize: 11,
              color: KostaraColors.dustyBlue,
            ),
          ),
          const SizedBox(height: KostaraSpacing.xs),
          Text(
            unit.namaUnit,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: KostaraSpacing.md),
          Row(
            children: [
              Text(
                '${FormatHelper.rupiah(unit.hargaSewa)}/bln',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: KostaraColors.deepOcean,
                    ),
              ),
            ],
          ),
          if (unit.fasilitas.isNotEmpty) ...[
            const SizedBox(height: KostaraSpacing.sm),
            Text(
              unit.fasilitas,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: KostaraColors.onSurfaceMuted,
                  ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: KostaraSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${unit.fotos.length} foto',
                  style: KostaraTextStyles.mono(
                    fontSize: 10,
                    color: KostaraColors.onSurfaceMuted,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, size: 20),
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Ubah & Foto')),
                  PopupMenuItem(value: 'delete', child: Text('Hapus')),
                ],
                onSelected: (value) {
                  if (value == 'edit') {
                    _editUnit(unit);
                  } else if (value == 'delete') {
                    _deleteUnit(unit);
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  KostaraSpacing.page,
                  KostaraSpacing.page,
                  KostaraSpacing.page,
                  widget.bottomInset + 80,
                ),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: KostaraTwoToneTitle(
                          eyebrow: 'DAFTAR PROPERTI',
                          firstText: 'KELOLA',
                          secondText: 'UNIT.',
                          fontSize: 26,
                        ),
                      ),
                      const SizedBox(width: KostaraSpacing.sm),
                      KostaraCircleIconButton(
                        icon: Icons.refresh_rounded,
                        tooltip: 'Muat ulang',
                        onPressed: _load,
                      ),
                    ],
                  ),
                  const SizedBox(height: KostaraSpacing.lg),
                  _buildFilterPills(),
                  const SizedBox(height: KostaraSpacing.xl),
                  if (_isLoading)
                    const Center(
                      child: CircularProgressIndicator(
                        color: KostaraColors.deepOcean,
                      ),
                    )
                  else if (_errorMessage != null)
                    KostaraStateView.error(
                      message: _errorMessage!,
                      onAction: _load,
                    )
                  else if (_units.isEmpty)
                    KostaraStateView.empty(
                      title: 'Belum ada unit',
                      message:
                          'Tambah unit pertama untuk mulai mengelola properti.',
                      actionLabel: 'Tambah Unit',
                      onAction: _addUnit,
                    )
                  else
                    ..._units.map(_buildCard),
                ],
              ),
            ),
            Positioned(
              right: KostaraSpacing.page,
              bottom: widget.bottomInset,
              child: KostaraPillButton(
                label: '+ Tambah Unit',
                icon: Icons.add,
                onPressed: _addUnit,
                expand: false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
