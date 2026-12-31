import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/pengumuman_model.dart';
import '../../providers/komplain_pengumuman_provider.dart';
import '../../widgets/kostara_bento_card.dart';
import '../../widgets/kostara_pill_button.dart';

class KelolaPengumumanScreen extends StatefulWidget {
  const KelolaPengumumanScreen({super.key});

  @override
  State<KelolaPengumumanScreen> createState() =>
      _KelolaPengumumanScreenState();
}

class _KelolaPengumumanScreenState extends State<KelolaPengumumanScreen> {
  final TextEditingController _judulCtrl = TextEditingController();
  final TextEditingController _isiCtrl = TextEditingController();
  PengumumanModel? _editingPengumuman;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<KomplainPengumumanProvider>().fetchPengumuman();
    });
  }

  @override
  void dispose() {
    _judulCtrl.dispose();
    _isiCtrl.dispose();
    super.dispose();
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

  String? _validateForm() {
    if (_judulCtrl.text.trim().isEmpty) return 'Judul wajib diisi.';
    if (_isiCtrl.text.trim().isEmpty) return 'Isi pengumuman wajib diisi.';
    return null;
  }

  Future<void> _openPengumumanForm({PengumumanModel? item}) async {
    _editingPengumuman = item;
    _judulCtrl.text = item?.judul ?? '';
    _isiCtrl.text = item?.isi ?? '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: KostaraColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(KostaraRadius.lg)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: MediaQuery.of(sheetContext).viewInsets +
              const EdgeInsets.all(KostaraSpacing.page),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: KostaraColors.softTaupe.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(KostaraRadius.full),
                ),
              ),
              const SizedBox(height: KostaraSpacing.lg),
              Text(
                _editingPengumuman == null ? 'Tambah Pengumuman' : 'Edit Pengumuman',
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
              const SizedBox(height: KostaraSpacing.md),
              TextField(
                controller: _judulCtrl,
                maxLength: 255,
                decoration: const InputDecoration(labelText: 'Judul'),
              ),
              const SizedBox(height: KostaraSpacing.md),
              TextField(
                controller: _isiCtrl,
                maxLines: 5,
                minLines: 3,
                decoration: const InputDecoration(labelText: 'Isi Pengumuman'),
              ),
              const SizedBox(height: KostaraSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: KostaraSpacing.md),
                  Expanded(
                    child: FilledButton(
                      onPressed: providerIsSubmitting
                          ? null
                          : () async {
                              final error = _validateForm();
                              if (error != null) {
                                ScaffoldMessenger.of(sheetContext)
                                    .showSnackBar(SnackBar(content: Text(error)));
                                return;
                              }

                              final saveError =
                                  _editingPengumuman == null
                                      ? await context
                                          .read<KomplainPengumumanProvider>()
                                          .createPengumuman(
                                            judul: _judulCtrl.text.trim(),
                                            isi: _isiCtrl.text.trim(),
                                          )
                                      : await context
                                          .read<KomplainPengumumanProvider>()
                                          .updatePengumuman(
                                            _editingPengumuman!.id,
                                            judul: _judulCtrl.text.trim(),
                                            isi: _isiCtrl.text.trim(),
                                          );

                              if (!sheetContext.mounted) return;
                              if (saveError != null) {
                                ScaffoldMessenger.of(sheetContext)
                                    .showSnackBar(
                                      SnackBar(
                                        content: Text(saveError),
                                        backgroundColor: KostaraColors.error,
                                      ),
                                    );
                                return;
                              }

                              Navigator.pop(sheetContext);
                              if (!mounted) return;
                              _showMessage(
                                _editingPengumuman == null
                                    ? 'Pengumuman berhasil ditambahkan.'
                                    : 'Pengumuman berhasil diperbarui.',
                              );
                            },
                      child: const Text('Simpan'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: KostaraSpacing.md),
            ],
          ),
        );
      },
    );
    if (!mounted) return;
    _judulCtrl.clear();
    _isiCtrl.clear();
    _editingPengumuman = null;
  }

  bool get providerIsSubmitting =>
      context.read<KomplainPengumumanProvider>().isSubmitting;

  Future<void> _hapusPengumuman(PengumumanModel item) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus pengumuman?'),
        content: const Text('Pengumuman ini akan dihapus secara permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: KostaraColors.error,
              foregroundColor: KostaraColors.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (!mounted || yakin != true) return;

    final error = await context
        .read<KomplainPengumumanProvider>()
        .deletePengumuman(item.id);
    if (!mounted) return;
    if (error != null) {
      _showMessage(error, isError: true);
      return;
    }
    _showMessage('Pengumuman berhasil dihapus.');
  }

  Widget _buildPengumumanCard(PengumumanModel item) {
    final pembuat = item.creatorName?.trim().isNotEmpty == true
        ? item.creatorName!.trim()
        : '-';
    final tanggal =
        item.createdAt != null && item.createdAt!.isNotEmpty
            ? item.createdAt!
            : 'Tanggal tidak tersedia';

    return Padding(
      padding: const EdgeInsets.only(bottom: KostaraSpacing.md),
      child: BentoCard(
        padding: const EdgeInsets.all(KostaraSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
              ],
            ),
            const SizedBox(height: KostaraSpacing.md),
            Text(item.isi, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: KostaraSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pembuat',
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: KostaraColors.onSurfaceMuted),
                      ),
                      Text(pembuat),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dibuat',
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: KostaraColors.onSurfaceMuted),
                      ),
                      Text(tanggal),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: KostaraSpacing.md),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                KostaraPillButton(
                  label: 'Edit',
                  outlined: true,
                  expand: false,
                  onPressed: () => _openPengumumanForm(item: item),
                ),
                const SizedBox(width: KostaraSpacing.md),
                KostaraPillButton(
                  label: 'Hapus',
                  outlined: true,
                  expand: false,
                  onPressed: () => _hapusPengumuman(item),
                ),
              ],
            ),
          ],
        ),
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
            const Icon(Icons.announcement_outlined, size: 34),
            const SizedBox(height: KostaraSpacing.sm),
            Text(
              'Belum ada pengumuman',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: KostaraSpacing.xs),
            Text(
              'Buat pengumuman baru melalui tombol tambah.',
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
              'Gagal memuat pengumuman',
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
                  .fetchPengumuman(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KomplainPengumumanProvider>();
    final items = provider.pengumumanList;

    return Scaffold(
      appBar: AppBar(title: const Text('Papan Pengumuman')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openPengumumanForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => provider.fetchPengumuman(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  KostaraSpacing.page,
                  KostaraSpacing.md,
                  KostaraSpacing.page,
                  KostaraSpacing.xl,
                ),
                children: [
                  if (provider.isLoadingPengumuman && items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: KostaraSpacing.xl),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (provider.errorPengumuman != null &&
                      items.isEmpty)
                    _buildErrorState(provider.errorPengumuman!)
                  else if (items.isEmpty)
                    _buildEmptyState()
                  else ...items.map(_buildPengumumanCard),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
