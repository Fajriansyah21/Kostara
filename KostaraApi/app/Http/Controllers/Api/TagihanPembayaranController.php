<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\KontrakSewa;
use App\Models\Pembayaran;
use App\Models\Tagihan;
use App\Models\TransaksiKeuangan;
use App\Services\PdfBundleService;
use App\Services\WhatsAppService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\Validator;
use Symfony\Component\HttpFoundation\Response;

class TagihanPembayaranController extends Controller
{
    public function __construct(
        private readonly WhatsAppService $waService,
        private readonly PdfBundleService $pdfService,
    ) {}

    private function formatTagihan(Tagihan $t): array
    {
        $approvedSum = (float) $t->pembayaran
            ->where('status_konfirmasi', 'disetujui')
            ->sum('nominal_bayar');

        $pendingSum = (float) $t->pembayaran
            ->where('status_konfirmasi', 'menunggu')
            ->sum('nominal_bayar');

        $data = $t->toArray();
        $data['total_dibayar'] = round($approvedSum, 2);
        $data['total_menunggu_konfirmasi'] = round($pendingSum, 2);
        $data['sisa_pembayaran'] = round(max(0, (float) $t->nominal - $approvedSum), 2);
        $data['pembayaran'] = $t->pembayaran->map(function (Pembayaran $p) {
            $arr = $p->toArray();
            $arr['bukti_transfer_url'] = $p->bukti_transfer_path
                ? '/api/files/private/bukti_bayar/' . basename($p->bukti_transfer_path)
                : null;
            $arr['kuitansi_url'] = $p->status_konfirmasi === 'disetujui'
                ? '/api/pembayaran/' . $p->id . '/kuitansi'
                : null;
            return $arr;
        })->values()->all();

        return $data;
    }

    public function tagihanSaya(Request $request): JsonResponse
    {
        $items = Tagihan::with(['kontrak.unit', 'pembayaran'])
            ->whereHas('kontrak', fn($q) => $q->where('user_id', $request->user()->id))
            ->orderBy('jatuh_tempo')
            ->get()
            ->map(fn($t) => $this->formatTagihan($t));

        return response()->json([
            'status' => 'success',
            'data' => $items,
        ], 200);
    }

    public function storePembayaran(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'tagihan_id' => 'required|integer',
            'metode_bayar' => 'required|in:cash,transfer',
            'nominal_bayar' => 'required|numeric|gt:0',
            'bukti_transfer' => 'required_if:metode_bayar,transfer|nullable|image|mimes:jpg,jpeg,png,webp|max:4096',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        $tagihan = Tagihan::with(['kontrak', 'pembayaran'])->find($request->input('tagihan_id'));
        if (!$tagihan) {
            return response()->json([
                'status' => 'error',
                'message' => 'Tagihan tidak ditemukan.',
            ], 404);
        }

        if ($tagihan->kontrak->user_id !== $request->user()->id) {
            return response()->json([
                'status' => 'error',
                'message' => 'Anda tidak memiliki izin membayar tagihan ini.',
            ], 403);
        }

        if ($tagihan->status_tagihan === 'lunas') {
            return response()->json([
                'status' => 'error',
                'message' => 'Tagihan ini sudah lunas.',
            ], 409);
        }

        $nominalBayar = round((float) $request->input('nominal_bayar'), 2);
        $approvedSum = (float) $tagihan->pembayaran->where('status_konfirmasi', 'disetujui')->sum('nominal_bayar');
        $pendingSum = (float) $tagihan->pembayaran->where('status_konfirmasi', 'menunggu')->sum('nominal_bayar');
        $sisaTersedia = round((float) $tagihan->nominal - $approvedSum - $pendingSum, 2);

        if ($nominalBayar > $sisaTersedia) {
            return response()->json([
                'status' => 'error',
                'message' => 'Nominal melebihi sisa tagihan yang dapat dibayar (tersedia: Rp ' . number_format(max(0, $sisaTersedia), 0, ',', '.') . ').',
            ], 400);
        }

        $buktiPath = null;
        if ($request->hasFile('bukti_transfer')) {
            $buktiPath = $request->file('bukti_transfer')->store('bukti_bayar', 'private');
        }

        $pembayaran = DB::transaction(function () use ($tagihan, $request, $nominalBayar, $buktiPath) {
            $bayar = Pembayaran::create([
                'tagihan_id' => $tagihan->id,
                'metode_bayar' => (string) $request->input('metode_bayar'),
                'nominal_bayar' => $nominalBayar,
                'bukti_transfer_path' => $buktiPath,
                'status_konfirmasi' => 'menunggu',
                'tanggal_bayar' => now(),
            ]);

            $tagihan->update(['status_tagihan' => 'menunggu_konfirmasi']);

            return $bayar;
        });

        return response()->json([
            'status' => 'success',
            'message' => 'Pembayaran berhasil dikirim dan menunggu konfirmasi admin.',
            'data' => $pembayaran,
        ], 201);
    }

    public function adminIndex(Request $request): JsonResponse
    {
        $query = Tagihan::with(['kontrak.user', 'kontrak.unit', 'pembayaran'])
            ->orderBy('jatuh_tempo');

        if ($request->filled('status')) {
            $status = (string) $request->query('status');
            if ($status === 'menunggak') {
                $query->whereIn('status_tagihan', ['belum_bayar', 'terlambat'])
                    ->whereDate('jatuh_tempo', '<', now()->toDateString());
            } elseif (in_array($status, ['belum_bayar', 'menunggu_konfirmasi', 'lunas', 'terlambat'], true)) {
                $query->where('status_tagihan', $status);
            } else {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Filter status tagihan tidak valid.',
                ], 400);
            }
        }

        if ($request->filled('jenis')) {
            $jenis = (string) $request->query('jenis');
            if (!in_array($jenis, ['sewa_lunas', 'cicilan_sewa', 'sampah'], true)) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Filter jenis tagihan tidak valid.',
                ], 400);
            }
            $query->where('jenis_tagihan', $jenis);
        }

        if ($request->filled('periode')) {
            $query->where('periode', (string) $request->query('periode'));
        }

        $items = $query->get()->map(fn($t) => $this->formatTagihan($t));

        return response()->json([
            'status' => 'success',
            'data' => $items,
        ], 200);
    }

    public function generateSampah(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'periode' => ['required', 'regex:/^\d{4}-(0[1-9]|1[0-2])$/'],
            'nominal' => 'required|numeric|gt:0',
            'jatuh_tempo' => 'required|date',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        $periode = (string) $request->input('periode');
        $nominal = (float) $request->input('nominal');
        $jatuhTempo = (string) $request->input('jatuh_tempo');

        $kontraks = KontrakSewa::whereIn('status_kontrak', ['aktif', 'menunggak'])->get();
        if ($kontraks->isEmpty()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Belum ada kontrak aktif untuk diterbitkan tagihan sampah.',
            ], 400);
        }

        $created = 0;
        $skipped = 0;

        DB::transaction(function () use ($kontraks, $periode, $nominal, $jatuhTempo, &$created, &$skipped) {
            foreach ($kontraks as $kontrak) {
                $exists = Tagihan::where('kontrak_id', $kontrak->id)
                    ->where('jenis_tagihan', 'sampah')
                    ->where('periode', $periode)
                    ->exists();

                if ($exists) {
                    $skipped++;
                    continue;
                }

                Tagihan::create([
                    'kontrak_id' => $kontrak->id,
                    'jenis_tagihan' => 'sampah',
                    'periode' => $periode,
                    'nominal' => $nominal,
                    'jatuh_tempo' => $jatuhTempo,
                    'status_tagihan' => 'belum_bayar',
                ]);
                $created++;
            }
        });

        if ($created === 0) {
            return response()->json([
                'status' => 'error',
                'message' => "Tagihan sampah periode {$periode} sudah dibuat untuk seluruh kontrak aktif.",
            ], 409);
        }

        return response()->json([
            'status' => 'success',
            'message' => "Berhasil menerbitkan {$created} tagihan sampah periode {$periode}.",
            'data' => [
                'periode' => $periode,
                'created_count' => $created,
                'skipped_count' => $skipped,
            ],
        ], 201);
    }

    public function remindWa(int $id): JsonResponse
    {
        $tagihan = Tagihan::with(['kontrak.user.verifikasi', 'kontrak.unit'])->find($id);
        if (!$tagihan) {
            return response()->json([
                'status' => 'error',
                'message' => 'Tagihan tidak ditemukan.',
            ], 404);
        }

        if ($tagihan->status_tagihan === 'lunas') {
            return response()->json([
                'status' => 'error',
                'message' => 'Tagihan sudah lunas, pengingat tidak diperlukan.',
            ], 400);
        }

        $user = $tagihan->kontrak->user;
        $phone = $user->no_hp ?: $user->verifikasi?->no_wa_darurat;

        if (empty($phone)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Nomor WhatsApp penyewa tidak tersedia.',
            ], 400);
        }

        $unitKode = $tagihan->kontrak->unit->kode_unit;
        $jenis = strtoupper(str_replace('_', ' ', $tagihan->jenis_tagihan));
        $nominalStr = 'Rp ' . number_format((float) $tagihan->nominal, 0, ',', '.');
        $tgl = $tagihan->jatuh_tempo->format('d/m/Y');

        $pesan = "Halo {$user->nama_lengkap}, pengingat tagihan Kostara unit {$unitKode}: {$jenis} periode {$tagihan->periode} sebesar {$nominalStr}, jatuh tempo {$tgl}. Terima kasih.";

        $sent = $this->waService->sendMessage($phone, $pesan);
        if (!$sent['ok']) {
            return response()->json([
                'status' => 'error',
                'message' => $sent['message'],
                'data' => ['wa_link' => $sent['wa_link']],
            ], 500);
        }

        $tagihan->update(['reminder_sent_at' => now()]);

        return response()->json([
            'status' => 'success',
            'message' => 'Pengingat WhatsApp berhasil diproses.',
            'data' => [
                'tagihan_id' => $tagihan->id,
                'mode' => $sent['mode'],
                'wa_link' => $sent['wa_link'],
                'reminder_sent_at' => $tagihan->reminder_sent_at,
            ],
        ], 200);
    }

    public function konfirmasi(Request $request, int $id): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'status_konfirmasi' => 'required|in:disetujui,ditolak',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
            ], 400);
        }

        $admin = $request->user();
        $decision = (string) $request->input('status_konfirmasi');

        $response = DB::transaction(function () use ($id, $admin, $decision) {
            $pembayaran = Pembayaran::with(['tagihan.kontrak.unit'])->lockForUpdate()->find($id);
            if (!$pembayaran) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Data pembayaran tidak ditemukan.',
                ], 404);
            }

            if ($pembayaran->status_konfirmasi !== 'menunggu') {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Pembayaran ini sudah diproses sebelumnya.',
                ], 409);
            }

            $tagihan = $pembayaran->tagihan;
            $kontrak = $tagihan->kontrak;

            if ($decision === 'ditolak') {
                $pembayaran->update([
                    'status_konfirmasi' => 'ditolak',
                    'confirmed_by' => $admin->id,
                    'confirmed_at' => now(),
                ]);

                $approvedSum = (float) Pembayaran::where('tagihan_id', $tagihan->id)
                    ->where('status_konfirmasi', 'disetujui')
                    ->sum('nominal_bayar');

                $hasPending = Pembayaran::where('tagihan_id', $tagihan->id)
                    ->where('status_konfirmasi', 'menunggu')
                    ->exists();

                if ($approvedSum >= (float) $tagihan->nominal) {
                    $statusTagihan = 'lunas';
                } elseif ($hasPending) {
                    $statusTagihan = 'menunggu_konfirmasi';
                } else {
                    $statusTagihan = $tagihan->jatuh_tempo->isPast() ? 'terlambat' : 'belum_bayar';
                }

                $tagihan->update(['status_tagihan' => $statusTagihan]);

                return [
                    'type' => 'ditolak',
                    'pembayaran' => $pembayaran->fresh(),
                ];
            }

            // Disetujui
            $nomorKuitansi = 'KWT-' . now()->format('Ym') . '-' . str_pad((string) $pembayaran->id, 4, '0', STR_PAD_LEFT);

            $pembayaran->update([
                'status_konfirmasi' => 'disetujui',
                'nomor_kuitansi' => $nomorKuitansi,
                'confirmed_by' => $admin->id,
                'confirmed_at' => now(),
            ]);

            $approvedSum = (float) Pembayaran::where('tagihan_id', $tagihan->id)
                ->where('status_konfirmasi', 'disetujui')
                ->sum('nominal_bayar');

            $hasPending = Pembayaran::where('tagihan_id', $tagihan->id)
                ->where('status_konfirmasi', 'menunggu')
                ->exists();

            if ($approvedSum >= (float) $tagihan->nominal) {
                $tagihan->update(['status_tagihan' => 'lunas']);
            } elseif ($hasPending) {
                $tagihan->update(['status_tagihan' => 'menunggu_konfirmasi']);
            } else {
                $tagihan->update([
                    'status_tagihan' => $tagihan->jatuh_tempo->isPast() ? 'terlambat' : 'belum_bayar',
                ]);
            }

            if (in_array($tagihan->jenis_tagihan, ['sewa_lunas', 'cicilan_sewa'], true) && $kontrak->status_kontrak === 'menunggu_bayar') {
                $kontrak->update(['status_kontrak' => 'aktif']);
                $kontrak->unit->update(['status' => 'terisi']);
            }

            TransaksiKeuangan::create([
                'jenis' => 'pemasukan',
                'kategori' => $tagihan->jenis_tagihan === 'sampah' ? 'sampah' : 'sewa',
                'nominal' => $pembayaran->nominal_bayar,
                'deskripsi' => 'Pembayaran ' . str_replace('_', ' ', $tagihan->jenis_tagihan) . ' unit ' . $kontrak->unit->kode_unit . ' (' . $nomorKuitansi . ')',
                'tanggal' => now()->toDateString(),
                'pembayaran_id' => $pembayaran->id,
                'created_by' => $admin->id,
            ]);

            return [
                'type' => 'disetujui',
                'pembayaran' => $pembayaran->fresh(),
            ];
        });

        if ($response instanceof JsonResponse) {
            return $response;
        }

        /** @var Pembayaran $pembayaran */
        $pembayaran = $response['pembayaran'];

        if ($response['type'] === 'ditolak') {
            return response()->json([
                'status' => 'success',
                'message' => 'Pembayaran ditolak.',
                'data' => $pembayaran,
            ], 200);
        }

        // Generate PDF kuitansi setelah transaksi DB berhasil commit
        try {
            $this->pdfService->generateKuitansi($pembayaran);
        } catch (\Throwable $e) {
            Log::error('Gagal generate kuitansi PDF: ' . $e->getMessage());
        }

        $pembayaran->refresh();

        return response()->json([
            'status' => 'success',
            'message' => 'Pembayaran disetujui, kuitansi diterbitkan, dan pemasukan tercatat di arus kas.',
            'data' => [
                'pembayaran' => $pembayaran,
                'kuitansi_url' => '/api/pembayaran/' . $pembayaran->id . '/kuitansi',
            ],
        ], 200);
    }

    public function kuitansi(Request $request, int $id): Response
    {
        $pembayaran = Pembayaran::with(['tagihan.kontrak.user', 'tagihan.kontrak.unit'])->find($id);
        if (!$pembayaran) {
            return response()->json([
                'status' => 'error',
                'message' => 'Data pembayaran tidak ditemukan.',
            ], 404);
        }

        $user = $request->user();
        if ($user->role !== 'admin' && $pembayaran->tagihan->kontrak->user_id !== $user->id) {
            return response()->json([
                'status' => 'error',
                'message' => 'Anda tidak memiliki izin mengakses kuitansi ini.',
            ], 403);
        }

        if ($pembayaran->status_konfirmasi !== 'disetujui') {
            return response()->json([
                'status' => 'error',
                'message' => 'Kuitansi hanya tersedia untuk pembayaran yang sudah disetujui.',
            ], 400);
        }

        $disk = Storage::disk('private');
        if (empty($pembayaran->file_kuitansi_path) || !$disk->exists($pembayaran->file_kuitansi_path)) {
            $this->pdfService->generateKuitansi($pembayaran);
            $pembayaran->refresh();
        }

        if ($request->boolean('download') || str_contains((string) $request->header('Accept'), 'application/pdf')) {
            return response()->file(
                $disk->path($pembayaran->file_kuitansi_path),
                [
                    'Content-Type' => 'application/pdf',
                    'Cache-Control' => 'private, no-store, max-age=0',
                ]
            );
        }

        return response()->json([
            'status' => 'success',
            'data' => [
                'nomor_kuitansi' => $pembayaran->nomor_kuitansi,
                'nominal_bayar' => (float) $pembayaran->nominal_bayar,
                'metode_bayar' => $pembayaran->metode_bayar,
                'tanggal_bayar' => $pembayaran->tanggal_bayar,
                'confirmed_at' => $pembayaran->confirmed_at,
                'pdf_url' => '/api/files/private/kuitansi/' . basename($pembayaran->file_kuitansi_path),
                'download_url' => '/api/pembayaran/' . $pembayaran->id . '/kuitansi?download=1',
            ],
        ], 200);
    }
}
