<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Pengumuman;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class PengumumanController extends Controller
{
    public function index(): JsonResponse
    {
        $items = Pengumuman::with('creator:id,nama_lengkap')
            ->latest()
            ->get();

        return response()->json([
            'status' => 'success',
            'data' => $items,
        ], 200);
    }

    public function store(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'judul' => 'required|string|max:255',
            'isi' => 'required|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        $pengumuman = Pengumuman::create([
            'judul' => trim((string) $request->input('judul')),
            'isi' => trim((string) $request->input('isi')),
            'created_by' => $request->user()->id,
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Pengumuman berhasil dibuat.',
            'data' => $pengumuman->load('creator:id,nama_lengkap'),
        ], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $pengumuman = Pengumuman::find($id);
        if (!$pengumuman) {
            return response()->json([
                'status' => 'error',
                'message' => 'Pengumuman tidak ditemukan.',
            ], 404);
        }

        $validator = Validator::make($request->all(), [
            'judul' => 'sometimes|required|string|max:255',
            'isi' => 'sometimes|required|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        if ($request->has('judul')) {
            $pengumuman->judul = trim((string) $request->input('judul'));
        }
        if ($request->has('isi')) {
            $pengumuman->isi = trim((string) $request->input('isi'));
        }
        $pengumuman->save();

        return response()->json([
            'status' => 'success',
            'message' => 'Pengumuman berhasil diperbarui.',
            'data' => $pengumuman->fresh()->load('creator:id,nama_lengkap'),
        ], 200);
    }

    public function destroy(int $id): JsonResponse
    {
        $pengumuman = Pengumuman::find($id);
        if (!$pengumuman) {
            return response()->json([
                'status' => 'error',
                'message' => 'Pengumuman tidak ditemukan.',
            ], 404);
        }

        $pengumuman->delete();

        return response()->json([
            'status' => 'success',
            'message' => 'Pengumuman berhasil dihapus.',
        ], 200);
    }
}
