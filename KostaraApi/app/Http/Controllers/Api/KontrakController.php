<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\KontrakSewa;
use App\Models\Tagihan;
use App\Models\UnitKontrakan;
use App\Services\PdfBundleService;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\Validator;
use RuntimeException;

class KontrakController extends Controller
{
    public function __construct(private readonly PdfBundleService $pdfService) {}

    private function formatKontrak(KontrakSewa $k): array
    {
        $data = $k->toArray();
        $data['perjanjian_url'] = $k->dokumen_perjanjian_path
            ? '/api/files/private/perjanjian/' . basename($k->dokumen_perjanjian_path)
            : null;
        $data['pdf_rt_url'] = $k->pdf_rt_path
            ? '/api/files/private/pdf_rt/' . basename($k->pdf_rt_path)
            : null;
        return $data;
    }

    public function store(Request $request): JsonResponse
    {
        $user = $request->user();
        $verif = $user->verifikasi;

        if (!$verif || $verif->status_verifikasi !== 'disetujui') {
            return response()->json([
                'status' => 'error',
                'message' => 'Verifikasi identitas (KTP, KK, foto wajah) harus disetujui admin sebelum mengajukan sewa.',
            ], 400);
        }

        $validator = Validator::make($request->all(), [
            'unit_id' => 'required|integer',
            'tanggal_mulai' => 'required|date',
            'tanggal_selesai' => 'required|date|after:tanggal_mulai',
            'skema_bayar' => 'required|in:lunas,cicil',
            'jumlah_cicilan' => 'nullable|integer|min:2|max:12',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        $result = DB::transaction(function () use ($request, $user) {
            $unit = UnitKontrakan::lockForUpdate()->find($request->input('unit_id'));
            if (!$unit) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Unit kontrakan tidak ditemukan.',
                ], 404);
            }

            if ($unit->status !== 'kosong') {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Unit tidak tersedia (status saat ini: ' . $unit->status . ').',
                ], 409);
            }

            $existingAktif = KontrakSewa::where('user_id', $user->id)
                ->where('unit_id', $unit->id)
                ->whereIn('status_kontrak', ['menunggu_bayar', 'aktif', 'menunggak'])
                ->exists();

            if ($existingAktif) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Anda sudah memiliki pengajuan atau kontrak aktif pada unit ini.',
                ], 409);
            }

            $tglMulai = Carbon::parse($request->input('tanggal_mulai'));
            $tglSelesai = Carbon::parse($request->input('tanggal_selesai'));
            $skema = (string) $request->input('skema_bayar');
            $harga = (float) $unit->harga_sewa;

            $kontrak = KontrakSewa::create([
                'user_id' => $user->id,
                'unit_id' => $unit->id,
                'tanggal_mulai' => $tglMulai->toDateString(),
                'tanggal_selesai' => $tglSelesai->toDateString(),
                'harga_kesepakatan' => $harga,
                'skema_bayar' => $skema,
                'status_kontrak' => 'menunggu_bayar',
            ]);

            $unit->update(['status' => 'dipesan']);

            if ($skema === 'lunas') {
                Tagihan::create([
                    'kontrak_id' => $kontrak->id,
                    'jenis_tagihan' => 'sewa_lunas',
                    'periode' => $tglMulai->format('Y-m'),
                    'nominal' => $harga,
                    'jatuh_tempo' => $tglMulai->toDateString(),
                    'status_tagihan' => 'belum_bayar',
                ]);
            } else {
                $jmlCicilan = (int) $request->input('jumlah_cicilan', 2);
                $nominalPerTermin = floor(($harga / $jmlCicilan) * 100) / 100;
                $akumulasi = 0.0;

                for ($i = 0; $i < $jmlCicilan; $i++) {
                    $jatuhTempo = $tglMulai->copy()->addMonthsNoOverflow($i);
                    $nominal = ($i === $jmlCicilan - 1)
                        ? round($harga - $akumulasi, 2)
                        : $nominalPerTermin;
                    $akumulasi += $nominal;

                    Tagihan::create([
                        'kontrak_id' => $kontrak->id,
                        'jenis_tagihan' => 'cicilan_sewa',
                        'periode' => $jatuhTempo->format('Y-m'),
                        'nominal' => $nominal,
                        'jatuh_tempo' => $jatuhTempo->toDateString(),
                        'status_tagihan' => 'belum_bayar',
                    ]);
                }
            }

            $kontrak->load(['unit.fotos', 'tagihan']);

            return response()->json([
                'status' => 'success',
                'message' => 'Pengajuan kontrak sewa berhasil dikirim.',
                'data' => $this->formatKontrak($kontrak),
            ], 201);
        });

        return $result;
    }

    public function saya(Request $request): JsonResponse
    {
        $items = KontrakSewa::with(['unit.fotos', 'tagihan'])
            ->where('user_id', $request->user()->id)
            ->latest()
            ->get()
            ->map(fn($k) => $this->formatKontrak($k));

        return response()->json([
            'status' => 'success',
            'data' => $items,
        ], 200);
    }

    public function adminIndex(Request $request): JsonResponse
    {
        $query = KontrakSewa::with(['user.verifikasi', 'unit', 'tagihan'])->latest();

        if ($request->filled('status')) {
            $status = (string) $request->query('status');
            if (!in_array($status, ['menunggu_bayar', 'aktif', 'menunggak', 'selesai', 'dibatalkan'], true)) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Filter status kontrak tidak valid.',
                ], 400);
            }
            $query->where('status_kontrak', $status);
        }

        $items = $query->get()->map(fn($k) => $this->formatKontrak($k));

        return response()->json([
            'status' => 'success',
            'data' => $items,
        ], 200);
    }

    public function uploadPerjanjian(Request $request, int $id): JsonResponse
    {
        $kontrak = KontrakSewa::find($id);
        if (!$kontrak) {
            return response()->json([
                'status' => 'error',
                'message' => 'Kontrak sewa tidak ditemukan.',
            ], 404);
        }

        $validator = Validator::make($request->all(), [
            'dokumen' => 'required|file|mimes:pdf|max:5120',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        $disk = Storage::disk('private');
        if ($kontrak->dokumen_perjanjian_path) {
            $disk->delete($kontrak->dokumen_perjanjian_path);
        }

        $path = $request->file('dokumen')->store('perjanjian', 'private');
        $kontrak->update(['dokumen_perjanjian_path' => $path]);

        return response()->json([
            'status' => 'success',
            'message' => 'Dokumen perjanjian sewa berhasil diunggah.',
            'data' => $this->formatKontrak($kontrak->fresh()->load(['user', 'unit'])),
        ], 200);
    }

    public function generatePdfRt(int $id): JsonResponse
    {
        $kontrak = KontrakSewa::with(['user.verifikasi', 'unit'])->find($id);
        if (!$kontrak) {
            return response()->json([
                'status' => 'error',
                'message' => 'Kontrak sewa tidak ditemukan.',
            ], 404);
        }

        try {
            $path = $this->pdfService->generateBundelRt($kontrak);
        } catch (RuntimeException $e) {
            return response()->json([
                'status' => 'error',
                'message' => $e->getMessage(),
            ], 400);
        } catch (\Throwable $e) {
            return response()->json([
                'status' => 'error',
                'message' => 'Gagal membuat bundel PDF Pak RT: ' . $e->getMessage(),
            ], 500);
        }

        return response()->json([
            'status' => 'success',
            'message' => 'Bundel PDF identitas untuk Pak RT berhasil dibuat.',
            'data' => [
                'kontrak_id' => $kontrak->id,
                'filename' => basename($path),
                'pdf_rt_url' => '/api/files/private/pdf_rt/' . basename($path),
            ],
        ], 200);
    }
}
