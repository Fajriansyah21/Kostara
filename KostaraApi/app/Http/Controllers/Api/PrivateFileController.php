<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\KontrakSewa;
use App\Models\Pembayaran;
use App\Models\VerifikasiPenyewa;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\Response;
use App\Models\LaporanKerusakan;

class PrivateFileController extends Controller
{
    private const ALLOWED_JENIS = [
        'ktp',
        'kk',
        'wajah',
        'bukti_bayar',
        'perjanjian',
        'pdf_rt',
        'kuitansi',
        'kerusakan',
    ];

    public function show(Request $request, string $jenis, string $filename): Response
    {
        if (!in_array($jenis, self::ALLOWED_JENIS, true)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Jenis dokumen tidak ditemukan.',
            ], 404);
        }

        if ($filename !== basename($filename) || str_contains($filename, '..')) {
            return response()->json([
                'status' => 'error',
                'message' => 'Nama berkas tidak valid.',
            ], 400);
        }

        $relativePath = $jenis . '/' . $filename;

        if (!Storage::disk('private')->exists($relativePath)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Berkas tidak ditemukan.',
            ], 404);
        }

        $user = $request->user();

        if ($user->role !== 'admin') {
            $authorized = match ($jenis) {
                'ktp' => VerifikasiPenyewa::where('user_id', $user->id)
                    ->where('foto_ktp_path', $relativePath)
                    ->exists(),
                'kk' => VerifikasiPenyewa::where('user_id', $user->id)
                    ->where('foto_kk_path', $relativePath)
                    ->exists(),
                'wajah' => VerifikasiPenyewa::where('user_id', $user->id)
                    ->where('foto_wajah_path', $relativePath)
                    ->exists(),
                'bukti_bayar' => Pembayaran::where('bukti_transfer_path', $relativePath)
                    ->whereHas('tagihan.kontrak', fn($q) => $q->where('user_id', $user->id))
                    ->exists(),
                'kuitansi' => Pembayaran::where('file_kuitansi_path', $relativePath)
                    ->whereHas('tagihan.kontrak', fn($q) => $q->where('user_id', $user->id))
                    ->exists(),
                'perjanjian' => KontrakSewa::where('user_id', $user->id)
                    ->where('dokumen_perjanjian_path', $relativePath)
                    ->exists(),
                'pdf_rt' => false,
                default => false,
                'kerusakan' => LaporanKerusakan::where('foto_kerusakan_path', $relativePath)
                    ->whereHas('kontrak', fn($q) => $q->where('user_id', $user->id))
                    ->exists(),
            };

            if (!$authorized) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Anda tidak memiliki izin mengakses berkas ini.',
                ], 403);
            }
        }

        return response()->file(
            Storage::disk('private')->path($relativePath),
            ['Cache-Control' => 'private, no-store, max-age=0']
        );
    }
}
