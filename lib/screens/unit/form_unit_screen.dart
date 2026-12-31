import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/format_helper.dart';
import '../../models/unit_model.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/unit_provider.dart';
import '../../widgets/kostara_bento_card.dart';
import '../../widgets/kostara_header.dart';
import '../../widgets/kostara_pill_button.dart';

class FormUnitScreen extends StatefulWidget {
  final UnitModel? unit;

  const FormUnitScreen({super.key, this.unit});

  @override
  State<FormUnitScreen> createState() => _FormUnitScreenState();
}

class _FormUnitScreenState extends State<FormUnitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _kodeController = TextEditingController();
  final _namaController = TextEditingController();
  final _hargaController = TextEditingController();
  final _fasilitasController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _imagePicker = ImagePicker();

  UnitModel? _unit;
  String _status = 'kosong';
  bool _isSubmitting = false;

  bool get _isEditing => _unit != null;

  @override
  void initState() {
    super.initState();
    _unit = widget.unit;
    _fillForm(_unit);
  }

  void _fillForm(UnitModel? unit) {
    _kodeController.text = unit?.kodeUnit ?? '';
    _namaController.text = unit?.namaUnit ?? '';
    _hargaController.text = unit == null ? '' : unit.hargaSewa.toString();
    _fasilitasController.text = unit?.fasilitas ?? '';
    _deskripsiController.text = unit?.deskripsi ?? '';
    _status = unit?.status ?? 'kosong';
  }

  @override
  void dispose() {
    _kodeController.dispose();
    _namaController.dispose();
    _hargaController.dispose();
    _fasilitasController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    final payload = <String, dynamic>{
      'kode_unit': _kodeController.text.trim(),
      'nama_unit': _namaController.text.trim(),
      'harga_sewa': FormatHelper.toDoubleSafe(
        _hargaController.text.trim().replaceAll(',', '.'),
      ),
      'fasilitas': _fasilitasController.text.trim(),
      'deskripsi': _deskripsiController.text.trim().isEmpty
          ? null
          : _deskripsiController.text.trim(),
      'status': _status,
    };

    try {
      final (savedUnit, error) = await context.read<UnitProvider>().saveUnit(
        id: _unit?.id,
        payload: payload,
      );
      if (!mounted) return;
      if (savedUnit == null) {
        _showMessage(error ?? 'Unit belum berhasil disimpan.');
        return;
      }

      // Menyegarkan dashboard secara aman agar error dashboard lama tidak menggagalkan simpan unit
      try {
        await context.read<DashboardProvider>().fetchDashboard();
      } catch (_) {
        // Mengabaikan error refresh dashboard sementara dashboard belum dimigrasi ke Supabase
      }
      if (!mounted) return;

      if (_unit == null) {
        setState(() {
          _unit = savedUnit;
          _fillForm(savedUnit);
        });
        _showMessage('Unit berhasil ditambahkan. Kamu bisa mengunggah foto kamar.');
      } else {
        setState(() => _unit = savedUnit);
        _showMessage('Perubahan unit berhasil disimpan.');
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<ImageSource?> _chooseImageSource() async {
    if (kIsWeb) return ImageSource.gallery;
    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: KostaraColors.surfaceCard,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Kamera'),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Galeri'),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _askPhotoCaption() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keterangan foto'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 120,
          decoration: const InputDecoration(
            hintText: 'Contoh: Kondisi kamar saat ini',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Lewati'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _addPhoto() async {
    final unit = _unit;
    if (unit == null) return;
    final source = await _chooseImageSource();
    if (source == null || !mounted) return;

    final XFile? file = await _imagePicker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 1600,
    );
    if (file == null || !mounted) return;

    final extension = file.name.split('.').last.toLowerCase();
    if (!{'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
      _showMessage('Format foto harus JPG, JPEG, PNG, atau WebP.');
      return;
    }

    final Uint8List bytes = await file.readAsBytes();
    if (bytes.length > 4 * 1024 * 1024) {
      _showMessage('Ukuran foto maksimal 4 MB.');
      return;
    }

    final caption = await _askPhotoCaption();
    if (!mounted) return;

    setState(() => _isSubmitting = true);
    try {
      final error = await context.read<UnitProvider>().uploadFotoUnit(
        unit.id,
        bytes: bytes,
        filename: file.name,
        keterangan: caption?.isEmpty == true ? null : caption,
      );
      if (!mounted) return;
      if (error != null) {
        _showMessage(error);
      } else {
        final refreshed = await context.read<UnitProvider>().refreshUnitDetail(unit.id);
        if (!mounted) return;
        if (refreshed != null) setState(() => _unit = refreshed);
        _showMessage('Foto berhasil diunggah.');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _deletePhoto(FotoUnitModel photo) async {
    final unit = _unit;
    if (unit == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus foto?'),
        content: const Text('Foto kamar ini akan dihapus dari unit.'),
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
    if (confirmed != true || !mounted) return;

    setState(() => _isSubmitting = true);
    try {
      final error = await context.read<UnitProvider>().deleteFotoUnit(
        unit.id,
        photo.id,
      );
      if (!mounted) return;
      if (error != null) {
        _showMessage(error);
      } else {
        final refreshed = await context.read<UnitProvider>().refreshUnitDetail(unit.id);
        if (!mounted) return;
        if (refreshed != null) setState(() => _unit = refreshed);
        _showMessage('Foto berhasil dihapus.');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        if (subtitle != null) ...[
          const SizedBox(height: KostaraSpacing.xs),
          Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }

  Widget _buildPhotoSection() {
    final unit = _unit;
    return BentoCard(
      tone: BentoTone.light,
      radius: KostaraRadius.lg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Foto Kondisi Kamar',
            subtitle: unit == null
                ? 'Foto dapat diunggah setelah unit disimpan.'
                : 'Tampilkan kondisi kamar terkini kepada calon penghuni.',
          ),
          if (unit != null) ...[
            const SizedBox(height: KostaraSpacing.lg),
            if (unit.fotos.isEmpty)
              const Text('Belum ada foto untuk unit ini.')
            else
              Wrap(
                spacing: KostaraSpacing.md,
                runSpacing: KostaraSpacing.md,
                children: unit.fotos.map((photo) {
                  return SizedBox(
                    width: 148,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(KostaraRadius.md),
                          child: Stack(
                            children: [
                              Image.network(
                                photo.fileUrl.isEmpty
                                    ? photo.filePath
                                    : photo.fileUrl,
                                width: 148,
                                height: 112,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 148,
                                  height: 112,
                                  color: KostaraColors.surfaceMuted,
                                  child: const Icon(Icons.broken_image_outlined),
                                ),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: IconButton.filledTonal(
                                  tooltip: 'Hapus foto',
                                  onPressed: _isSubmitting
                                      ? null
                                      : () => _deletePhoto(photo),
                                  icon: const Icon(Icons.delete_outline_rounded),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (photo.keterangan?.trim().isNotEmpty == true) ...[
                          const SizedBox(height: KostaraSpacing.xs),
                          Text(
                            photo.keterangan!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: KostaraSpacing.lg),
            KostaraPillButton(
              label: 'Tambah Foto',
              icon: Icons.add_a_photo_outlined,
              isLoading: _isSubmitting,
              onPressed: _isSubmitting ? null : _addPhoto,
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _isEditing;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Ubah Unit' : 'Tambah Unit'),
      ),
      body: KostaraHeaderBackdrop(
        washHeight: 240,
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                KostaraSpacing.page,
                KostaraSpacing.md,
                KostaraSpacing.page,
                KostaraSpacing.section,
              ),
              children: [
                _sectionTitle(
                  'Informasi Unit',
                  subtitle: 'Atur identitas, harga, dan ketersediaan kamar.',
                ),
                const SizedBox(height: KostaraSpacing.lg),
                TextFormField(
                  controller: _kodeController,
                  maxLength: 30,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Kode Unit',
                    hintText: 'A-01',
                    counterText: '',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Kode unit wajib diisi.';
                    }
                    if (value.trim().length > 30) {
                      return 'Kode unit maksimal 30 karakter.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: KostaraSpacing.md),
                TextFormField(
                  controller: _namaController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Unit',
                    hintText: 'Unit Tipe A - Lantai 1',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nama unit wajib diisi.'
                      : null,
                ),
                const SizedBox(height: KostaraSpacing.md),
                TextFormField(
                  controller: _hargaController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Harga Sewa / Bulan',
                    prefixText: 'Rp ',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Harga sewa wajib diisi.';
                    }
                    final amount = double.tryParse(
                      value.trim().replaceAll(',', '.'),
                    );
                    if (amount == null || amount < 0) {
                      return 'Masukkan angka nol atau lebih.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: KostaraSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status Unit'),
                  items: const [
                    DropdownMenuItem(value: 'kosong', child: Text('Kosong')),
                    DropdownMenuItem(value: 'dipesan', child: Text('Dipesan')),
                    DropdownMenuItem(value: 'terisi', child: Text('Terisi')),
                    DropdownMenuItem(value: 'perbaikan', child: Text('Perbaikan')),
                  ],
                  onChanged: _isSubmitting
                      ? null
                      : (value) {
                          if (value != null) setState(() => _status = value);
                        },
                ),
                const SizedBox(height: KostaraSpacing.md),
                TextFormField(
                  controller: _fasilitasController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Fasilitas',
                    hintText: 'Contoh: Kamar mandi dalam, AC, Wi-Fi',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: KostaraSpacing.md),
                TextFormField(
                  controller: _deskripsiController,
                  minLines: 3,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi',
                    hintText: 'Ceritakan detail unit yang perlu diketahui.',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: KostaraSpacing.lg),
                KostaraPillButton(
                  label: isEditing ? 'Simpan Perubahan' : 'Simpan Unit',
                  icon: Icons.check_rounded,
                  isLoading: _isSubmitting,
                  onPressed: _isSubmitting ? null : _save,
                ),
                const SizedBox(height: KostaraSpacing.xl),
                _buildPhotoSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
