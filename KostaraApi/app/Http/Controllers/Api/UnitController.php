<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\FotoUnit;
use App\Models\UnitKontrakan;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\Validator;

class UnitController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = UnitKontrakan::with('fotos')->orderBy('kode_unit');

        if ($request->filled('status')) {
            $status = (string) $request->query('status');
            if (!in_array($status, ['kosong', 'dipesan', 'terisi', 'perbaikan'], true)) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Filter status tidak valid.',
                ], 400);
            }
            $query->where('status', $status);
        }

        return response()->json([
            'status' => 'success',
            'data' => $query->get(),
        ], 200);
    }

    public function show(int $id): JsonResponse
    {
        $unit = UnitKontrakan::with('fotos')->find($id);

        if (!$unit) {
            return response()->json([
                'status' => 'error',
                'message' => 'Unit kontrakan tidak ditemukan.',
            ], 404);
        }

        return response()->json([
            'status' => 'success',
            'data' => $unit,
        ], 200);
    }

    public function store(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'kode_unit' => 'required|string|max:30',
            'nama_unit' => 'required|string|max:255',
            'harga_sewa' => 'required|numeric|min:0',
            'fasilitas' => 'nullable|string',
            'deskripsi' => 'nullable|string',
            'status' => 'nullable|in:kosong,dipesan,terisi,perbaikan',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        $kode = trim((string) $request->input('kode_unit'));
        if (UnitKontrakan::where('kode_unit', $kode)->exists()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Kode unit sudah digunakan.',
            ], 409);
        }

        $unit = UnitKontrakan::create([
            'kode_unit' => $kode,
            'nama_unit' => trim((string) $request->input('nama_unit')),
            'harga_sewa' => $request->input('harga_sewa'),
            'fasilitas' => $request->input('fasilitas'),
            'deskripsi' => $request->input('deskripsi'),
            'status' => $request->input('status', 'kosong'),
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Unit kontrakan berhasil ditambahkan.',
            'data' => $unit->load('fotos'),
        ], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $unit = UnitKontrakan::find($id);
        if (!$unit) {
            return response()->json([
                'status' => 'error',
                'message' => 'Unit kontrakan tidak ditemukan.',
            ], 404);
        }

        $validator = Validator::make($request->all(), [
            'kode_unit' => 'sometimes|required|string|max:30',
            'nama_unit' => 'sometimes|required|string|max:255',
            'harga_sewa' => 'sometimes|required|numeric|min:0',
            'fasilitas' => 'sometimes|nullable|string',
            'deskripsi' => 'sometimes|nullable|string',
            'status' => 'sometimes|required|in:kosong,dipesan,terisi,perbaikan',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        if ($request->filled('kode_unit')) {
            $kode = trim((string) $request->input('kode_unit'));
            $exists = UnitKontrakan::where('kode_unit', $kode)
                ->where('id', '!=', $unit->id)
                ->exists();
            if ($exists) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Kode unit sudah digunakan unit lain.',
                ], 409);
            }
            $unit->kode_unit = $kode;
        }

        foreach (['nama_unit', 'harga_sewa', 'fasilitas', 'deskripsi', 'status'] as $field) {
            if ($request->has($field)) {
                $unit->{$field} = $request->input($field);
            }
        }

        $unit->save();

        return response()->json([
            'status' => 'success',
            'message' => 'Unit kontrakan berhasil diperbarui.',
            'data' => $unit->fresh()->load('fotos'),
        ], 200);
    }

    public function destroy(int $id): JsonResponse
    {
        $unit = UnitKontrakan::with('fotos')->find($id);
        if (!$unit) {
            return response()->json([
                'status' => 'error',
                'message' => 'Unit kontrakan tidak ditemukan.',
            ], 404);
        }

        $hasActiveContract = $unit->kontrakSewa()
            ->whereIn('status_kontrak', ['menunggu_bayar', 'aktif', 'menunggak'])
            ->exists();

        if ($hasActiveContract) {
            return response()->json([
                'status' => 'error',
                'message' => 'Unit tidak dapat dihapus karena masih memiliki kontrak aktif.',
            ], 409);
        }

        foreach ($unit->fotos as $foto) {
            Storage::disk('public')->delete($foto->file_path);
        }

        $unit->delete();

        return response()->json([
            'status' => 'success',
            'message' => 'Unit kontrakan berhasil dihapus.',
        ], 200);
    }

    public function uploadFoto(Request $request, int $id): JsonResponse
    {
        $unit = UnitKontrakan::find($id);
        if (!$unit) {
            return response()->json([
                'status' => 'error',
                'message' => 'Unit kontrakan tidak ditemukan.',
            ], 404);
        }

        $validator = Validator::make($request->all(), [
            'foto' => 'required|image|mimes:jpg,jpeg,png,webp|max:4096',
            'keterangan' => 'nullable|string|max:255',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        $path = $request->file('foto')->store('units', 'public');

        $foto = FotoUnit::create([
            'unit_id' => $unit->id,
            'file_path' => $path,
            'keterangan' => $request->input('keterangan'),
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Foto unit berhasil diunggah.',
            'data' => $foto,
        ], 201);
    }

    public function deleteFoto(int $id, int $fotoId): JsonResponse
    {
        $foto = FotoUnit::where('unit_id', $id)->find($fotoId);
        if (!$foto) {
            return response()->json([
                'status' => 'error',
                'message' => 'Foto unit tidak ditemukan.',
            ], 404);
        }

        Storage::disk('public')->delete($foto->file_path);
        $foto->delete();

        return response()->json([
            'status' => 'success',
            'message' => 'Foto unit berhasil dihapus.',
        ], 200);
    }
}
