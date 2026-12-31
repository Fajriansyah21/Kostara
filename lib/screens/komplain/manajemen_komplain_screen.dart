import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/komplain_model.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/komplain_pengumuman_provider.dart';
import '../../widgets/kostara_bento_card.dart';
import '../../widgets/kostara_pill_button.dart';
import '../../widgets/private_image.dart';
import '../../widgets/status_badge.dart';

class ManajemenKomplainScreen extends StatefulWidget {
  const ManajemenKomplainScreen({super.key});

  @override
  State<ManajemenKomplainScreen> createState() =>
      _ManajemenKomplainScreenState();
}

class _ManajemenKomplainScreenState extends State<ManajemenKomplainScreen> {
  static const List<String> _filters = [
    'Semua',
    'Menunggu',
    'Diproses',
    'Selesai',
  ];

  String _selectedFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<KomplainPengumumanProvider>().fetchKomplain();
    });
  }

  String? get _statusFilter => switch (_selectedFilter) {
        'Menunggu' => 'menunggu',
        'Diproses' => 'diproses',
        'Selesai' => 'selesai',
        _ => null,
      };

  String _tanggalLapor(String? raw) {
    if (raw == null || raw.isEmpty) return 'Tanggal tidak tersedia';
    final date = DateTime.tryParse(raw);
    if (date == null) return raw;
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? KostaraColors.error : null,
        ),
      );
  }

  Future<String?> _askCatatanAdmin(String actionLabel) async {
    final controller = TextEditingController();
    final catatan = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(actionLabel),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 4,
          maxLength: 1000,
          decoration: const InputDecoration(
            labelText: 'Catatan Admin (opsional, maks 1000 karakter)',
            alignLabelWithHint: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted) return null;
    return catatan;
  }

  Future<void> _ubahStatus(KomplainModel item) async {
    final nextStatus = item.nextStatus;
    if (nextStatus == null) return;

    final actionLabel = nextStatus == 'diproses'
        ? 'Proses Komplain'
        : 'Tandai Selesai';
    final catatan = await _askCatatanAdmin(actionLabel);
    if (!mounted || catatan == null) return;

    final provider = context.read<KomplainPengumumanProvider>();
    final error = await provider.updateStatusKomplain(
      item.id,
      status: nextStatus,
      catatanAdmin: catatan,
    );
    if (!mounted) return;
    if (error != null) {
      _showMessage(error, isError: true);
      return;
    }

    // Menyegarkan ringkasan dashboard secara aman setelah status komplain diperbarui
    try {
      await context.read<DashboardProvider>().fetchDashboard();
    } catch (_) {}
    if (!mounted) return;
    _showMessage(
      nextStatus == 'diproses'
          ? 'Komplain berhasil diproses.'
          : 'Komplain berhasil diselesaikan.',
    );
  }

  Widget _buildFilterBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _filters.map((filter) {
          return Padding(
            padding: const EdgeInsets.only(right: KostaraSpacing.sm),
            child: FilterChip(
              label: Text(filter),
              selected: _selectedFilter == filter,
              onSelected: (_) async {
                setState(() => _selectedFilter = filter);
                await context
                    .read<KomplainPengumumanProvider>()
                    .fetchKomplain(status: _statusFilter);
                if (!mounted) return;
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildKomplainCard(KomplainModel item) {
    final unitAndTenant = <String>[
      if (item.kodeUnit?.trim().isNotEmpty == true) item.kodeUnit!.trim(),
      if (item.namaUnit?.trim().isNotEmpty == true) item.namaUnit!.trim(),
      if (item.namaPenyewa?.trim().isNotEmpty == true)
        item.namaPenyewa!.trim(),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: KostaraSpacing.md),
      child: BentoCard(
        padding: const EdgeInsets.all(KostaraSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    item.judul,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: KostaraSpacing.sm),
                StatusBadge(status: item.status),
              ],
            ),
            if (unitAndTenant.isNotEmpty) ...[
              const SizedBox(height: KostaraSpacing.xs),
              Text(
                unitAndTenant.join(' · '),
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: KostaraColors.onSurfaceMuted),
              ),
            ],
            const SizedBox(height: KostaraSpacing.md),
            Text(item.deskripsi, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: KostaraSpacing.sm),
            Text(
              'Dilaporkan ${_tanggalLapor(item.createdAt)}',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: KostaraColors.onSurfaceMuted),
            ),
            if (item.catatanAdmin?.trim().isNotEmpty == true) ...[
              const SizedBox(height: KostaraSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(KostaraSpacing.md),
                decoration: BoxDecoration(
                  color: KostaraColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(KostaraRadius.md),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Catatan Admin',
                      style: Theme.of(context)
                          .textTheme
                          .labelMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: KostaraSpacing.xs),
                    Text(item.catatanAdmin!),
                  ],
                ),
              ),
            ],
            if (item.fotoKerusakanPath?.isNotEmpty == true ||
                item.fotoKerusakanUrl?.isNotEmpty == true) ...[
              const SizedBox(height: KostaraSpacing.md),
              // Memuat foto kerusakan langsung dari bucket privat dokumen-privat
              PrivateImage(
                url: item.fotoKerusakanPath ?? item.fotoKerusakanUrl,
                width: double.infinity,
                height: 190,
                label: item.judul,
                enablePreview: true,
              ),
            ],
            const SizedBox(height: KostaraSpacing.md),
            if (item.bisaDiproses)
              KostaraPillButton(
                label: 'Proses Komplain',
                icon: Icons.build_circle_outlined,
                onPressed: () => _ubahStatus(item),
              )
            else if (item.bisaDiselesaikan)
              KostaraPillButton(
                label: 'Tandai Selesai',
                icon: Icons.task_alt_rounded,
                onPressed: () => _ubahStatus(item),
              )
            else
              Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: KostaraColors.success,
                    size: 18,
                  ),
                  const SizedBox(width: KostaraSpacing.xs),
                  Text(
                    'Sudah selesai',
                    style: Theme.of(context)
                        .textTheme
                        .labelLarge
                        ?.copyWith(color: KostaraColors.success),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KomplainPengumumanProvider>();
    final items = provider.komplainList;

    return Scaffold(
      appBar: AppBar(title: const Text('Manajemen Komplain')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              KostaraSpacing.page,
              KostaraSpacing.md,
              KostaraSpacing.page,
              KostaraSpacing.sm,
            ),
            child: _buildFilterBar(),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => provider.fetchKomplain(status: _statusFilter),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  KostaraSpacing.page,
                  KostaraSpacing.sm,
                  KostaraSpacing.page,
                  KostaraSpacing.xl,
                ),
                children: [
                  if (provider.isLoadingKomplain && items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: KostaraSpacing.xl),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (provider.errorKomplain != null && items.isEmpty)
                    _buildErrorState(provider.errorKomplain!)
                  else if (items.isEmpty)
                    _buildEmptyState()
                  else ...items.map(_buildKomplainCard),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.only(top: KostaraSpacing.xl),
      child: BentoCard(
        tone: BentoTone.muted,
        child: Column(
          children: [
            const Icon(Icons.inbox_outlined, size: 34),
            const SizedBox(height: KostaraSpacing.sm),
            Text(
              'Belum ada komplain',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: KostaraSpacing.xs),
            Text(
              'Laporan kerusakan akan tampil di sini.',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: KostaraColors.onSurfaceMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Padding(
      padding: const EdgeInsets.only(top: KostaraSpacing.xl),
      child: BentoCard(
        tone: BentoTone.warm,
        child: Column(
          children: [
            const Icon(Icons.cloud_off_rounded, size: 34),
            const SizedBox(height: KostaraSpacing.sm),
            Text(
              'Gagal memuat komplain',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: KostaraSpacing.xs),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: KostaraSpacing.md),
            KostaraPillButton(
              label: 'Coba Lagi',
              icon: Icons.refresh_rounded,
              expand: false,
              onPressed: () => context
                  .read<KomplainPengumumanProvider>()
                  .fetchKomplain(status: _statusFilter),
            ),
          ],
        ),
      ),
    );
  }
}
