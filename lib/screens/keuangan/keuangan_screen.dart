import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_theme.dart';
import '../../core/format_helper.dart';
import '../../models/kontrak_model.dart';
import '../../models/tagihan_model.dart';
import '../../models/transaksi_keuangan_model.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/keuangan_provider.dart';
import '../../providers/penghuni_provider.dart';
import '../penghuni/detail_penghuni_screen.dart';
import '../../widgets/kostara_bento_card.dart';
import '../../widgets/kostara_pill_button.dart';
import '../../widgets/status_badge.dart';

class KeuanganScreen extends StatefulWidget {
  final double bottomInset;

  const KeuanganScreen({super.key, required this.bottomInset});

  @override
  State<KeuanganScreen> createState() => _KeuanganScreenState();
}

class _KeuanganScreenState extends State<KeuanganScreen> {
  int _tabIndex = 0; // 0: Arus Kas, 1: Tagihan & WA
  String _transaksiFilter = 'Semua';
  String _tagihanJenisFilter = 'Semua';
  String _tagihanStatusFilter = 'Semua';

  String _formJenis = 'pengeluaran';
  String _formKategori = 'tukang';
  final TextEditingController _formNominalCtrl = TextEditingController();
  final TextEditingController _formDeskripsiCtrl = TextEditingController();
  String? _formTanggal;
  TransaksiKeuanganModel? _editingTransaksi;

  static const List<String> _bulanNama = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<KeuanganProvider>().fetchKeuangan();
      context.read<PenghuniProvider>().fetchAll();
    });
  }

  @override
  void dispose() {
    _formNominalCtrl.dispose();
    _formDeskripsiCtrl.dispose();
    super.dispose();
  }

  List<String> _kategoriOptions() {
    return _formJenis == 'pemasukan'
        ? const ['sewa', 'sampah', 'lainnya']
        : const ['tukang', 'cat', 'token_listrik_umum', 'sampah', 'lainnya'];
  }

  String _jenisLabelRamah(String kategori) {
    if (kategori == 'token_listrik_umum') return 'Token Listrik Umum';
    return '${kategori[0].toUpperCase()}${kategori.substring(1)}';
  }

  String _bulanLabel(String bulan) {
    final parts = bulan.split('-');
    if (parts.length != 2) return bulan;
    final m = int.tryParse(parts[1]) ?? 1;
    final y = int.tryParse(parts[0]) ?? DateTime.now().year;
    return '${_bulanNama[m.clamp(1, 12) - 1]} $y';
  }

  (int year, int month) _parseBulan(String bulan) {
    final parts = bulan.split('-');
    return (
      int.tryParse(parts.firstOrNull ?? '2026') ?? DateTime.now().year,
      int.tryParse(parts.lastOrNull ?? '1') ?? 1,
    );
  }

  void _gantiBulan(int delta) {
    final (y, m) = _parseBulan(context.read<KeuanganProvider>().selectedBulan);
    var bulan = m + delta;
    var tahun = y;
    if (bulan < 1) {
      bulan = 12;
      tahun -= 1;
    } else if (bulan > 12) {
      bulan = 1;
      tahun += 1;
    }
    context.read<KeuanganProvider>().setBulan('$tahun-${bulan.toString().padLeft(2, '0')}');
  }

  Future<void> _pickTransaksiTanggal(BuildContext sheetContext) async {
    final initial = _formTanggal != null
        ? DateTime.tryParse(_formTanggal!)
        : DateTime.now();
    final picked = await showDatePicker(
      context: sheetContext,
      initialDate: initial ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (!sheetContext.mounted || picked == null) return;
    if (!mounted) return;
    setState(() {
      _formTanggal =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    });
  }

  String _tanggalID(String? tanggal) {
    if (tanggal == null || tanggal.isEmpty) return '-';
    final d = DateTime.tryParse(tanggal);
    if (d == null) return tanggal;
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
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

  KontrakModel? _cariKontrak(List<KontrakModel> kontrakList, int id) {
    for (final kontrak in kontrakList) {
      if (kontrak.id == id) return kontrak;
    }
    return null;
  }

  Future<void> _openTransaksiForm({TransaksiKeuanganModel? item}) async {
    _editingTransaksi = item;
    _formJenis = item?.jenis ?? 'pengeluaran';
    _formKategori = item?.kategori ?? _kategoriOptions().first;
    _formNominalCtrl.text = item?.nominal.toString() ?? '';
    _formDeskripsiCtrl.text = item?.deskripsi ?? '';
    _formTanggal = item?.tanggal;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: KostaraColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(KostaraRadius.lg)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setState) {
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
                    _editingTransaksi == null ? 'Catat Transaksi' : 'Edit Transaksi',
                    style: Theme.of(sheetContext).textTheme.titleMedium,
                  ),
                  const SizedBox(height: KostaraSpacing.md),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'pemasukan', label: Text('Pemasukan')),
                      ButtonSegment(value: 'pengeluaran', label: Text('Pengeluaran')),
                    ],
                    selected: {_formJenis},
                    onSelectionChanged: (set) {
                      setState(() {
                        _formJenis = set.first;
                        _formKategori = _kategoriOptions().first;
                      });
                    },
                  ),
                  const SizedBox(height: KostaraSpacing.md),
                  Text('Kategori', style: Theme.of(sheetContext).textTheme.labelMedium),
                  const SizedBox(height: KostaraSpacing.xs),
                  Wrap(
                    spacing: KostaraSpacing.sm,
                    runSpacing: KostaraSpacing.xs,
                    children: _kategoriOptions().map((kategori) {
                      return FilterChip(
                        label: Text(_jenisLabelRamah(kategori).toUpperCase()),
                        selected: _formKategori == kategori,
                        onSelected: (pilih) {
                          setState(() => _formKategori = kategori);
                        },
                      );
                    }).toList(),
                  ),
                  if (_formKategori == 'token_listrik_umum') ...[
                    const SizedBox(height: KostaraSpacing.xs),
                    Text(
                      'Khusus area bersama atau unit kosong/perbaikan.',
                      style: Theme.of(sheetContext).textTheme.bodySmall
                          ?.copyWith(color: KostaraColors.onSurfaceMuted),
                    ),
                  ],
                  const SizedBox(height: KostaraSpacing.md),
                  TextField(
                    controller: _formNominalCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Nominal',
                      hintText: '0',
                    ),
                  ),
                  const SizedBox(height: KostaraSpacing.md),
                  TextField(
                    controller: _formDeskripsiCtrl,
                    decoration: const InputDecoration(labelText: 'Deskripsi'),
                    maxLines: 2,
                  ),
                  const SizedBox(height: KostaraSpacing.md),
                  ListTile(
                    title: const Text('Tanggal'),
                    subtitle: Text(_tanggalID(_formTanggal)),
                    trailing: const Icon(Icons.calendar_today_rounded),
                    onTap: () => _pickTransaksiTanggal(sheetContext),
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
                          onPressed: () async {
                            final nominal = double.tryParse(_formNominalCtrl.text) ?? 0;
                            if (nominal <= 0) {
                              ScaffoldMessenger.of(sheetContext)
                                  .showSnackBar(const SnackBar(content: Text('Nominal harus lebih dari 0.')));
                              return;
                            }
                            if (_formDeskripsiCtrl.text.trim().isEmpty) {
                              ScaffoldMessenger.of(sheetContext)
                                  .showSnackBar(const SnackBar(content: Text('Deskripsi wajib diisi.')));
                              return;
                            }
                            if (_formTanggal == null || DateTime.tryParse(_formTanggal!) == null) {
                              ScaffoldMessenger.of(sheetContext)
                                  .showSnackBar(const SnackBar(content: Text('Tanggal tidak valid.')));
                              return;
                            }

                            final error = _editingTransaksi == null
                                ? await context.read<KeuanganProvider>().createTransaksi(
                                    jenis: _formJenis,
                                    kategori: _formKategori,
                                    nominal: nominal,
                                    deskripsi: _formDeskripsiCtrl.text.trim(),
                                    tanggal: _formTanggal!,
                                  )
                                : await context.read<KeuanganProvider>().updateTransaksi(
                                    _editingTransaksi!.id,
                                    jenis: _formJenis,
                                    kategori: _formKategori,
                                    nominal: nominal,
                                    deskripsi: _formDeskripsiCtrl.text.trim(),
                                    tanggal: _formTanggal!,
                                  );

                            if (!sheetContext.mounted) return;
                            if (error != null) {
                              ScaffoldMessenger.of(sheetContext)
                                  .showSnackBar(SnackBar(content: Text(error), backgroundColor: KostaraColors.error));
                              return;
                            }

                            Navigator.pop(sheetContext, 'simpan');
                            if (!mounted) return;
                            try {
                              await context.read<DashboardProvider>().fetchDashboard();
                            } catch (_) {}
                            if (!mounted) return;
                            _showMessage('Transaksi berhasil disimpan.');
                          },
                          child: Text(_editingTransaksi == null ? 'Simpan' : 'Perbarui'),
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
      },
    );
    if (!mounted) return;
    _formNominalCtrl.clear();
    _formDeskripsiCtrl.clear();
    _formTanggal = null;
    _editingTransaksi = null;
    _formJenis = 'pengeluaran';
    _formKategori = _kategoriOptions().first;
  }

  Widget _buildRingkasanKartu(String judul, String nilai, Color warna) {
    return Expanded(
      child: BentoCard(
        padding: const EdgeInsets.all(KostaraSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(judul, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: KostaraSpacing.xs),
            Text(
              nilai,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: warna, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArusKas() {
    final keuangan = context.watch<KeuanganProvider>();
    final items = keuangan.transaksi.where((item) {
      if (_transaksiFilter == 'Semua') return true;
      return item.jenis == _transaksiFilter.toLowerCase();
    }).toList();

    return RefreshIndicator(
      onRefresh: () => keuangan.fetchKeuangan(bulan: keuangan.selectedBulan),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          KostaraSpacing.page,
          KostaraSpacing.lg,
          KostaraSpacing.page,
          widget.bottomInset + KostaraSpacing.lg,
        ),
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => _gantiBulan(-1),
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
              ),
              Expanded(
                child: TextButton(
                  onPressed: () async {
                    final (y, m) = _parseBulan(keuangan.selectedBulan);
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime(y, m),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (!mounted || picked == null) return;
                    await context.read<KeuanganProvider>().setBulan(
                          '${picked.year}-${picked.month.toString().padLeft(2, '0')}',
                        );
                  },
                  child: Text(
                    _bulanLabel(keuangan.selectedBulan),
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () => _gantiBulan(1),
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
          const SizedBox(height: KostaraSpacing.lg),
          Row(
            children: [
              _buildRingkasanKartu(
                  'Pemasukan', FormatHelper.rupiah(keuangan.pemasukan), KostaraColors.success),
              const SizedBox(width: KostaraSpacing.md),
              _buildRingkasanKartu(
                  'Pengeluaran', FormatHelper.rupiah(keuangan.pengeluaran), KostaraColors.error),
              const SizedBox(width: KostaraSpacing.md),
              _buildRingkasanKartu(
                  'Keuntungan Bersih',
                  FormatHelper.rupiah(keuangan.keuntunganBersih),
                  KostaraColors.deepOcean),
            ],
          ),
          const SizedBox(height: KostaraSpacing.lg),
          Row(
            children: [
              Expanded(
                child: KostaraPillButton(
                  label: 'Catat Transaksi',
                  icon: Icons.add_circle_outline,
                  onPressed: () => _openTransaksiForm(),
                  expand: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: KostaraSpacing.lg),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Semua', label: Text('Semua')),
              ButtonSegment(value: 'Pemasukan', label: Text('Pemasukan')),
              ButtonSegment(value: 'Pengeluaran', label: Text('Pengeluaran')),
            ],
            selected: {_transaksiFilter},
            onSelectionChanged: (set) => setState(() => _transaksiFilter = set.first),
          ),
          const SizedBox(height: KostaraSpacing.md),
          if (keuangan.isLoading)
            const Center(child: CircularProgressIndicator())
          else if (items.isEmpty)
            const Center(child: Text('Belum ada transaksi untuk periode ini.'))
          else
            ...items.map((item) => _buildTransaksiItem(item, keuangan)),
        ],
      ),
    );
  }

  Widget _buildTransaksiItem(TransaksiKeuanganModel item, KeuanganProvider keuangan) {
    final otomatis = !item.isManual;
    final warna = item.jenis == 'pemasukan' ? KostaraColors.success : KostaraColors.error;
    final tanda = item.jenis == 'pemasukan' ? '+' : '-';

    return Padding(
      padding: const EdgeInsets.only(bottom: KostaraSpacing.md),
      child: BentoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_jenisLabelRamah(item.kategori).toUpperCase()} · ${_tanggalID(item.tanggal)}',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: KostaraSpacing.xs),
                      Text(
                        item.deskripsi,
                        style: Theme.of(context).textTheme.bodyMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Text(
                  '$tanda ${FormatHelper.rupiah(item.nominal)}',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: warna, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            if (otomatis) ...[
              const SizedBox(height: KostaraSpacing.xs),
              Row(
                children: [
                  Icon(Icons.info_outline, size: 14, color: KostaraColors.onSurfaceMuted),
                  const SizedBox(width: KostaraSpacing.xs),
                  Text(
                    'Otomatis dari pembayaran',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: KostaraColors.onSurfaceMuted),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: KostaraSpacing.md),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  KostaraPillButton(
                    label: 'Edit',
                    outlined: true,
                    expand: false,
                    onPressed: () => _openTransaksiForm(item: item),
                  ),
                  const SizedBox(width: KostaraSpacing.md),
                  KostaraPillButton(
                    label: 'Hapus',
                    outlined: true,
                    expand: false,
                    onPressed: () => _hapusTransaksi(item, keuangan),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _hapusTransaksi(TransaksiKeuanganModel item, KeuanganProvider keuangan) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: const Text('Transaksi keuangan manual ini akan dihapus secara permanen.'),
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

    final error = await keuangan.deleteTransaksi(item.id);
    if (!mounted) return;
    if (error != null) {
      _showMessage(error, isError: true);
      return;
    }
    try {
      await context.read<DashboardProvider>().fetchDashboard();
    } catch (_) {}
    if (!mounted) return;
    _showMessage('Transaksi berhasil dihapus.');
  }

  String _jenisFilterValue(String label) => switch (label) {
        'Sewa' => 'sewa',
        'Cicilan' => 'cicilan_sewa',
        'Sampah' => 'sampah',
        _ => '',
      };

  String _statusFilterValue(String label) => switch (label) {
        'Belum Bayar' => 'belum_bayar',
        'Menunggu' => 'menunggu_konfirmasi',
        'Menunggak' => 'menunggak',
        'Lunas' => 'lunas',
        _ => '',
      };

  bool _tagihanCocok(TagihanModel tagihan, String jenisFilter, String statusFilter) {
    final jenis = _jenisFilterValue(jenisFilter);
    if (jenis.isNotEmpty && tagihan.jenisTagihan.toLowerCase() != jenis) return false;
    if (statusFilter == 'Menunggak') {
      final status = tagihan.statusTagihan.toLowerCase();
      final terlambat = status == 'belum_bayar' || status == 'terlambat';
      final tempo = tagihan.jatuhTempo;
      return terlambat && tempo != null && tempo.isBefore(DateTime.now());
    }
    final status = _statusFilterValue(statusFilter);
    if (status.isNotEmpty && tagihan.statusTagihan.toLowerCase() != status) return false;
    return true;
  }

  String? _waLinkDariError(String pesan) {
    const marker = 'WhatsApp: ';
    final index = pesan.indexOf(marker);
    if (index < 0) return null;
    return pesan.substring(index + marker.length).trim();
  }

  Future<void> _bukaWhatsApp(String url) async {
    if (!mounted) return;
    final uri = Uri.parse(url);
    if (!await canLaunchUrl(uri)) {
      if (!mounted) return;
      _showMessage('Tidak dapat membuka WhatsApp.', isError: true);
      return;
    }
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      _showMessage('Gagal membuka WhatsApp.', isError: true);
    }
  }

  Widget _buildTagihanWa() {
    final keuangan = context.watch<KeuanganProvider>();
    final penghuni = context.watch<PenghuniProvider>();
    final items = penghuni.tagihanList
        .where((t) => _tagihanCocok(t, _tagihanJenisFilter, _tagihanStatusFilter))
        .toList();

    return RefreshIndicator(
      onRefresh: () => penghuni.fetchAll(),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          KostaraSpacing.page,
          KostaraSpacing.lg,
          KostaraSpacing.page,
          widget.bottomInset + KostaraSpacing.lg,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: KostaraPillButton(
                  label: 'Generate Tagihan Sampah',
                  icon: Icons.receipt_long_outlined,
                  onPressed: () => _bukaFormGenerateSampah(keuangan, penghuni),
                  expand: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: KostaraSpacing.lg),
          Row(
            children: [
              Expanded(
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'Semua', label: Text('Semua')),
                    ButtonSegment(value: 'Sewa', label: Text('Sewa')),
                    ButtonSegment(value: 'Cicilan', label: Text('Cicilan')),
                    ButtonSegment(value: 'Sampah', label: Text('Sampah')),
                  ],
                  selected: {_tagihanJenisFilter},
                  onSelectionChanged: (set) => setState(() => _tagihanJenisFilter = set.first),
                ),
              ),
            ],
          ),
          const SizedBox(height: KostaraSpacing.md),
          Row(
            children: [
              Expanded(
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'Semua', label: Text('Semua')),
                    ButtonSegment(value: 'Belum Bayar', label: Text('Belum Bayar')),
                    ButtonSegment(value: 'Menunggu', label: Text('Menunggu')),
                    ButtonSegment(value: 'Menunggak', label: Text('Menunggak')),
                    ButtonSegment(value: 'Lunas', label: Text('Lunas')),
                  ],
                  selected: {_tagihanStatusFilter},
                  onSelectionChanged: (set) => setState(() => _tagihanStatusFilter = set.first),
                ),
              ),
            ],
          ),
          const SizedBox(height: KostaraSpacing.lg),
          if (penghuni.isLoading)
            const Center(child: CircularProgressIndicator())
          else if (items.isEmpty)
            const Center(child: Text('Belum ada tagihan.'))
          else
            ...items.map((tagihan) => _buildTagihanItem(tagihan, keuangan, penghuni)),
        ],
      ),
    );
  }

  Widget _buildTagihanItem(
    TagihanModel tagihan,
    KeuanganProvider keuangan,
    PenghuniProvider penghuni,
  ) {
    final kontrak = _cariKontrak(penghuni.kontrakList, tagihan.kontrakId);
    final namaPenyewa = tagihan.namaPenyewa.isNotEmpty
        ? tagihan.namaPenyewa
        : (kontrak?.user?.namaLengkap ?? '-');
    final kodeUnit = tagihan.kodeUnit.isNotEmpty
        ? tagihan.kodeUnit
        : (kontrak?.unit?.kodeUnit ?? '-');
    final isLunas = tagihan.statusTagihan.toLowerCase() == 'lunas';
    final jatuhTempo = _tanggalID(tagihan.jatuhTempo?.toIso8601String());

    return Padding(
      padding: const EdgeInsets.only(bottom: KostaraSpacing.md),
      child: BentoCard(
        child: InkWell(
          borderRadius: BorderRadius.circular(KostaraRadius.base),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DetailPenghuniScreen(kontrakId: tagihan.kontrakId),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(KostaraSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$kodeUnit · $namaPenyewa',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: KostaraSpacing.xs),
                          Text(
                            '${tagihan.jenisTagihan.toUpperCase()} · Periode ${tagihan.periode}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(status: tagihan.statusTagihan),
                  ],
                ),
                const SizedBox(height: KostaraSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Nominal', style: Theme.of(context).textTheme.labelSmall),
                          Text(FormatHelper.rupiah(tagihan.nominal)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Dibayar', style: Theme.of(context).textTheme.labelSmall),
                          Text(FormatHelper.rupiah(tagihan.totalDibayar)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Sisa', style: Theme.of(context).textTheme.labelSmall),
                          Text(FormatHelper.rupiah(tagihan.sisaPembayaran)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: KostaraSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Jatuh tempo', style: Theme.of(context).textTheme.labelSmall),
                          Text(jatuhTempo),
                        ],
                      ),
                    ),
                    if (tagihan.reminderSentAt != null) ...[
                      const SizedBox(width: KostaraSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Pengingat terakhir', style: Theme.of(context).textTheme.labelSmall),
                            Text(_tanggalID(tagihan.reminderSentAt!.toIso8601String())),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                if (!isLunas) ...[
                  const SizedBox(height: KostaraSpacing.md),
                  Align(
                    alignment: Alignment.centerRight,
                    child: KostaraPillButton(
                      label: 'Ingatkan WA',
                      icon: Icons.message_outlined,
                      expand: false,
                      onPressed: () async {
                        // Menyiapkan tautan wa.me dan mencatat reminder_sent_at di Supabase
                        final result = await keuangan.kirimPengingatWaTagihan(
                          tagihan,
                        );
                        if (!mounted) return;
                        try {
                          await penghuni.fetchAll();
                        } catch (_) {}
                        if (!mounted) return;
                        try {
                          await context.read<DashboardProvider>().fetchDashboard();
                        } catch (_) {}
                        if (!mounted) return;

                        final waLink = result.data?.waLink.isNotEmpty == true
                            ? result.data!.waLink
                            : _waLinkDariError(result.error ?? '');
                        if (waLink != null && waLink.isNotEmpty) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: const Text('Tautan WhatsApp tersedia.'),
                                action: SnackBarAction(
                                  label: 'Buka WA',
                                  onPressed: () => _bukaWhatsApp(waLink),
                                ),
                              ),
                            );
                        } else if (result.error != null) {
                          _showMessage(result.error!, isError: true);
                        } else {
                          _showMessage('Pengingat WhatsApp telah diproses.');
                        }
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _bukaFormGenerateSampah(
    KeuanganProvider keuangan,
    PenghuniProvider penghuni,
  ) async {
    final periodeCtrl = TextEditingController(text: FormatHelper.periodeSekarang());
    final nominalCtrl = TextEditingController(text: '30000');
    final jatuhTempoCtrl = TextEditingController();

    final now = DateTime.now();
    final periodeDate = DateTime.tryParse('${periodeCtrl.text}-01') ?? now;
    int defaultDay = 10;
    if (now.year == periodeDate.year &&
        now.month == periodeDate.month &&
        now.day > 10) {
      defaultDay = DateTime(periodeDate.year, periodeDate.month + 1, 0).day;
    }
    jatuhTempoCtrl.text =
        '${periodeDate.year}-${periodeDate.month.toString().padLeft(2, '0')}-${defaultDay.toString().padLeft(2, '0')}';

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
              Text('Generate Tagihan Sampah',
                  style: Theme.of(sheetContext).textTheme.titleMedium),
              const SizedBox(height: KostaraSpacing.md),
              TextField(
                controller: periodeCtrl,
                decoration: const InputDecoration(labelText: 'Periode (YYYY-MM)'),
              ),
              const SizedBox(height: KostaraSpacing.md),
              TextField(
                controller: nominalCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Nominal per tagihan'),
              ),
              const SizedBox(height: KostaraSpacing.md),
              ListTile(
                title: const Text('Jatuh Tempo'),
                subtitle: Text(_tanggalID(jatuhTempoCtrl.text.isEmpty ? null : jatuhTempoCtrl.text)),
                trailing: const Icon(Icons.calendar_today_rounded),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: sheetContext,
                    initialDate: DateTime.tryParse(jatuhTempoCtrl.text) ?? periodeDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2030),
                  );
                  if (!sheetContext.mounted || picked == null) return;
                  jatuhTempoCtrl.text =
                      '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                },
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
                      onPressed: () async {
                        final periode = periodeCtrl.text.trim();
                        final nominal = double.tryParse(nominalCtrl.text) ?? 0;
                        final jatuhTempo = jatuhTempoCtrl.text.trim();

                        if (!RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(periode)) {
                          ScaffoldMessenger.of(sheetContext)
                              .showSnackBar(const SnackBar(content: Text('Periode harus berformat YYYY-MM.')));
                          return;
                        }
                        if (nominal <= 0) {
                          ScaffoldMessenger.of(sheetContext)
                              .showSnackBar(const SnackBar(content: Text('Nominal harus lebih dari 0.')));
                          return;
                        }
                        if (jatuhTempo.isEmpty || DateTime.tryParse(jatuhTempo) == null) {
                          ScaffoldMessenger.of(sheetContext)
                              .showSnackBar(const SnackBar(content: Text('Jatuh tempo tidak valid.')));
                          return;
                        }

                        Navigator.pop(sheetContext);
                        if (!mounted) return;

                        final result =
                            await keuangan.generateTagihanSampah(
                              periode: periode,
                              nominal: nominal,
                              jatuhTempo: jatuhTempo,
                            );
                        if (!mounted) return;
                        try {
                          await penghuni.fetchAll();
                        } catch (_) {}
                        if (!mounted) return;
                        try {
                          await context.read<DashboardProvider>().fetchDashboard();
                        } catch (_) {}
                        if (!mounted) return;

                        if (result.data != null) {
                          _showMessage(
                            result.data!.message.isNotEmpty
                                ? result.data!.message
                                : 'Diterbitkan ${result.data!.createdCount} tagihan baru.',
                          );
                        } else if (result.error != null) {
                          _showMessage(result.error!, isError: true);
                        }
                      },
                      child: const Text('Buat Tagihan'),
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                KostaraSpacing.page,
                KostaraSpacing.lg,
                KostaraSpacing.page,
                KostaraSpacing.md,
              ),
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'arus_kas', label: Text('Arus Kas')),
                  ButtonSegment(value: 'tagihan_wa', label: Text('Tagihan & WA')),
                ],
                selected: {_tabIndex == 0 ? 'arus_kas' : 'tagihan_wa'},
                onSelectionChanged: (set) =>
                    setState(() => _tabIndex = set.first == 'arus_kas' ? 0 : 1),
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _tabIndex,
                children: [
                  _buildArusKas(),
                  _buildTagihanWa(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
