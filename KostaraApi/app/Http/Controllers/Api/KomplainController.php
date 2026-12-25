<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\KontrakSewa;
use App\Models\LaporanKerusakan;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class KomplainController extends Controller
{
    private function formatKomplain(LaporanKerusakan $k): array
    {
        $data = $k->toArray();
        $data['foto_kerusakan_url'] = $k->foto_kerusakan_path
            ? '/api/files/private/kerusakan/' . basename($k->foto_kerusakan_path)
            : null;
        return $data;
    }

    public function saya(Request $request): JsonResponse
    {
        $items = LaporanKerusakan::with('kontrak.unit')
            ->whereHas('kontrak', fn($q) => $q->where('user_id', $request->user()->id))
            ->latest()
            ->get()
            ->map(fn($k) => $this->formatKomplain($k));

        return response()->json([
            'status' => 'success',
            'data' => $items,
        ], 200);
    }

    public function store(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'kontrak_id' => 'nullable|integer',
            'judul' => 'required|string|max:255',
            'deskripsi' => 'required|string|max:2000',
            'foto_kerusakan' => 'nullable|image|mimes:jpg,jpeg,png,webp|max:4096',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        $user = $request->user();

        if ($request->filled('kontrak_id')) {
            $kontrak = KontrakSewa::find($request->input('kontrak_id'));
            if (!$kontrak) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Kontrak tidak ditemukan.',
                ], 404);
            }
            if ($kontrak->user_id !== $user->id) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Anda tidak memiliki izin melapor pada kontrak ini.',
                ], 403);
            }
        } else {
            $kontrak = KontrakSewa::where('user_id', $user->id)
                ->whereIn('status_kontrak', ['aktif', 'menunggak'])
                ->latest()
                ->first();

            if (!$kontrak) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Belum ada kontrak aktif untuk melaporkan kerusakan unit.',
                ], 400);
            }
        }

        $fotoPath = null;
        if ($request->hasFile('foto_kerusakan')) {
            $fotoPath = $request->file('foto_kerusakan')->store('kerusakan', 'private');
        }

        $laporan = LaporanKerusakan::create([
            'kontrak_id' => $kontrak->id,
            'judul' => trim((string) $request->input('judul')),
            'deskripsi' => trim((string) $request->input('deskripsi')),
            'foto_kerusakan_path' => $fotoPath,
            'status' => 'menunggu',
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Laporan kerusakan berhasil dikirim.',
            'data' => $this->formatKomplain($laporan->load('kontrak.unit')),
        ], 201);
    }

    public function adminIndex(Request $request): JsonResponse
    {
        $query = LaporanKerusakan::with(['kontrak.unit', 'kontrak.user'])->latest();

        if ($request->filled('status')) {
            $status = (string) $request->query('status');
            if (!in_array($status, ['menunggu', 'diproses', 'selesai'], true)) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Filter status komplain tidak valid.',
                ], 400);
            }
            $query->where('status', $status);
        }

        $items = $query->get()->map(fn($k) => $this->formatKomplain($k));

        return response()->json([
            'status' => 'success',
            'data' => $items,
        ], 200);
    }

    public function updateStatus(Request $request, int $id): JsonResponse
    {
        $laporan = LaporanKerusakan::find($id);
        if (!$laporan) {
            return response()->json([
                'status' => 'error',
                'message' => 'Laporan kerusakan tidak ditemukan.',
            ], 404);
        }

        $validator = Validator::make($request->all(), [
            'status' => 'required|in:menunggu,diproses,selesai',
            'catatan_admin' => 'nullable|string|max:1000',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
            ], 400);
        }

        $allowedNext = [
            'menunggu' => 'diproses',
            'diproses' => 'selesai',
            'selesai' => null,
        ];

        $target = (string) $request->input('status');
        if ($allowedNext[$laporan->status] !== $target) {
            return response()->json([
                'status' => 'error',
                'message' => "Transisi status tidak valid dari '{$laporan->status}' ke '{$target}'. Urutan wajib: menunggu → diproses → selesai.",
            ], 400);
        }

        $laporan->status = $target;
        if ($request->has('catatan_admin')) {
            $laporan->catatan_admin = $request->input('catatan_admin');
        }
        $laporan->save();

        return response()->json([
            'status' => 'success',
            'message' => 'Status laporan kerusakan diperbarui menjadi ' . $target . '.',
            'data' => $this->formatKomplain($laporan->fresh()->load(['kontrak.unit', 'kontrak.user'])),
        ], 200);
    }
}
