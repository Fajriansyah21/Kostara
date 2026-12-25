<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\VerifikasiPenyewa;
use App\Services\WhatsAppService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\Validator;

class VerifikasiController extends Controller
{
    public function __construct(private readonly WhatsAppService $waService) {}

    private function formatVerifikasi(VerifikasiPenyewa $v): array
    {
        $data = $v->toArray();
        $data['foto_ktp_url'] = $v->foto_ktp_path ? '/api/files/private/ktp/' . basename($v->foto_ktp_path) : null;
        $data['foto_kk_url'] = $v->foto_kk_path ? '/api/files/private/kk/' . basename($v->foto_kk_path) : null;
        $data['foto_wajah_url'] = $v->foto_wajah_path ? '/api/files/private/wajah/' . basename($v->foto_wajah_path) : null;
        return $data;
    }

    public function store(Request $request): JsonResponse
    {
        $user = $request->user();
        $existing = VerifikasiPenyewa::where('user_id', $user->id)->first();

        if ($existing && in_array($existing->status_verifikasi, ['menunggu', 'disetujui'], true)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Data verifikasi sudah dikirim dan berstatus ' . $existing->status_verifikasi . '.',
            ], 409);
        }

        $fileRule = $existing ? 'nullable|image|mimes:jpg,jpeg,png,webp|max:4096' : 'required|image|mimes:jpg,jpeg,png,webp|max:4096';

        $validator = Validator::make($request->all(), [
            'nik' => 'required|digits:16',
            'pekerjaan' => 'required|string|max:255',
            'no_wa_darurat' => 'required|string|max:20',
            'foto_ktp' => $fileRule,
            'foto_kk' => $fileRule,
            'foto_wajah' => $fileRule,
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        $nik = (string) $request->input('nik');
        $nikUsed = VerifikasiPenyewa::where('nik', $nik)
            ->when($existing, fn($q) => $q->where('id', '!=', $existing->id))
            ->exists();

        if ($nikUsed) {
            return response()->json([
                'status' => 'error',
                'message' => 'NIK sudah terdaftar oleh akun lain.',
            ], 409);
        }

        $waDarurat = $this->waService->normalizePhone((string) $request->input('no_wa_darurat'));
        if (!$this->waService->isValidIndonesianPhone($waDarurat)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Format nomor WA darurat tidak valid.',
            ], 400);
        }

        $disk = Storage::disk('private');

        $ktpPath = $existing?->foto_ktp_path;
        if ($request->hasFile('foto_ktp')) {
            if ($ktpPath) {
                $disk->delete($ktpPath);
            }
            $ktpPath = $request->file('foto_ktp')->store('ktp', 'private');
        }

        $kkPath = $existing?->foto_kk_path;
        if ($request->hasFile('foto_kk')) {
            if ($kkPath) {
                $disk->delete($kkPath);
            }
            $kkPath = $request->file('foto_kk')->store('kk', 'private');
        }

        $wajahPath = $existing?->foto_wajah_path;
        if ($request->hasFile('foto_wajah')) {
            if ($wajahPath) {
                $disk->delete($wajahPath);
            }
            $wajahPath = $request->file('foto_wajah')->store('wajah', 'private');
        }

        $payload = [
            'nik' => $nik,
            'pekerjaan' => trim((string) $request->input('pekerjaan')),
            'no_wa_darurat' => $waDarurat,
            'foto_ktp_path' => $ktpPath,
            'foto_kk_path' => $kkPath,
            'foto_wajah_path' => $wajahPath,
            'status_verifikasi' => 'menunggu',
            'catatan_revisi' => null,
            'verified_at' => null,
        ];

        if ($existing) {
            $existing->update($payload);
            $record = $existing->fresh();
            $statusCode = 200;
            $message = 'Revisi data verifikasi berhasil dikirim.';
        } else {
            $payload['user_id'] = $user->id;
            $record = VerifikasiPenyewa::create($payload);
            $statusCode = 201;
            $message = 'Data verifikasi berhasil diunggah.';
        }

        return response()->json([
            'status' => 'success',
            'message' => $message,
            'data' => $this->formatVerifikasi($record),
        ], $statusCode);
    }

    public function saya(Request $request): JsonResponse
    {
        $verif = VerifikasiPenyewa::where('user_id', $request->user()->id)->first();

        if (!$verif) {
            return response()->json([
                'status' => 'error',
                'message' => 'Anda belum mengunggah dokumen verifikasi identitas.',
            ], 404);
        }

        return response()->json([
            'status' => 'success',
            'data' => $this->formatVerifikasi($verif),
        ], 200);
    }

    public function adminIndex(Request $request): JsonResponse
    {
        $query = VerifikasiPenyewa::with('user')->latest();

        if ($request->filled('status')) {
            $status = (string) $request->query('status');
            if (!in_array($status, ['belum_lengkap', 'menunggu', 'disetujui', 'ditolak'], true)) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Filter status tidak valid.',
                ], 400);
            }
            $query->where('status_verifikasi', $status);
        }

        $items = $query->get()->map(fn($v) => $this->formatVerifikasi($v));

        return response()->json([
            'status' => 'success',
            'data' => $items,
        ], 200);
    }

    public function updateStatus(Request $request, int $id): JsonResponse
    {
        $verif = VerifikasiPenyewa::find($id);
        if (!$verif) {
            return response()->json([
                'status' => 'error',
                'message' => 'Data verifikasi tidak ditemukan.',
            ], 404);
        }

        $validator = Validator::make($request->all(), [
            'status_verifikasi' => 'required|in:disetujui,ditolak',
            'catatan_revisi' => 'required_if:status_verifikasi,ditolak|nullable|string|max:1000',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        $newStatus = (string) $request->input('status_verifikasi');
        $verif->update([
            'status_verifikasi' => $newStatus,
            'catatan_revisi' => $newStatus === 'ditolak' ? $request->input('catatan_revisi') : null,
            'verified_at' => $newStatus === 'disetujui' ? now() : null,
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Status verifikasi diperbarui menjadi ' . $newStatus . '.',
            'data' => $this->formatVerifikasi($verif->fresh()->load('user')),
        ], 200);
    }
}
