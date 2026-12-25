<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\KontrakSewa;
use App\Models\LaporanKerusakan;
use App\Models\Pembayaran;
use App\Models\TransaksiKeuangan;
use App\Models\UnitKontrakan;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class DashboardKeuanganController extends Controller
{
    public function dashboard(Request $request): JsonResponse
    {
        $periode = (string) $request->query('bulan', now()->format('Y-m'));
        if (!preg_match('/^\d{4}-(0[1-9]|1[0-2])$/', $periode)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Format parameter bulan harus YYYY-MM.',
            ], 400);
        }

        $date = Carbon::createFromFormat('Y-m', $periode);

        $totalUnit = UnitKontrakan::count();
        $terisi = UnitKontrakan::where('status', 'terisi')->count();
        $kosong = UnitKontrakan::where('status', 'kosong')->count();
        $menunggak = KontrakSewa::where('status_kontrak', 'menunggak')
            ->orWhere(function ($q) {
                $q->where('status_kontrak', 'aktif')
                    ->whereHas('tagihan', fn($tq) => $tq
                        ->whereIn('status_tagihan', ['belum_bayar', 'terlambat'])
                        ->whereDate('jatuh_tempo', '<', now()->toDateString()));
            })
            ->count();

        $pemasukan = (float) TransaksiKeuangan::where('jenis', 'pemasukan')
            ->whereYear('tanggal', $date->year)
            ->whereMonth('tanggal', $date->month)
            ->sum('nominal');

        $pengeluaran = (float) TransaksiKeuangan::where('jenis', 'pengeluaran')
            ->whereYear('tanggal', $date->year)
            ->whereMonth('tanggal', $date->month)
            ->sum('nominal');

        $komplainAktif = LaporanKerusakan::where('status', '!=', 'selesai')->count();
        $bayarMenunggu = Pembayaran::where('status_konfirmasi', 'menunggu')->count();

        return response()->json([
            'status' => 'success',
            'periode' => $periode,
            'data' => [
                'ringkasan_unit' => [
                    'total' => $totalUnit,
                    'terisi' => $terisi,
                    'kosong' => $kosong,
                    'menunggak' => $menunggak,
                ],
                'pemasukan_bulan_ini' => round($pemasukan, 2),
                'pengeluaran_bulan_ini' => round($pengeluaran, 2),
                'keuntungan_bersih' => round($pemasukan - $pengeluaran, 2),
                'komplain_aktif' => $komplainAktif,
                'pembayaran_menunggu_konfirmasi' => $bayarMenunggu,
            ],
        ], 200);
    }

    public function index(Request $request): JsonResponse
    {
        $query = TransaksiKeuangan::with('creator:id,nama_lengkap')
            ->orderByDesc('tanggal')
            ->orderByDesc('id');

        $periode = null;
        if ($request->filled('bulan')) {
            $periode = (string) $request->query('bulan');
            if (!preg_match('/^\d{4}-(0[1-9]|1[0-2])$/', $periode)) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Format parameter bulan harus YYYY-MM.',
                ], 400);
            }
            $date = Carbon::createFromFormat('Y-m', $periode);
            $query->whereYear('tanggal', $date->year)->whereMonth('tanggal', $date->month);
        }

        $items = $query->get();
        $totalPemasukan = (float) $items->where('jenis', 'pemasukan')->sum('nominal');
        $totalPengeluaran = (float) $items->where('jenis', 'pengeluaran')->sum('nominal');

        return response()->json([
            'status' => 'success',
            'periode' => $periode ?? 'semua',
            'data' => [
                'ringkasan' => [
                    'total_pemasukan' => round($totalPemasukan, 2),
                    'total_pengeluaran' => round($totalPengeluaran, 2),
                    'keuntungan_bersih' => round($totalPemasukan - $totalPengeluaran, 2),
                ],
                'transaksi' => $items,
            ],
        ], 200);
    }

    public function store(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'jenis' => 'required|in:pemasukan,pengeluaran',
            'kategori' => 'required|in:sewa,sampah,tukang,cat,token_listrik_umum,lainnya',
            'nominal' => 'required|numeric|gt:0',
            'deskripsi' => 'nullable|string|max:1000',
            'tanggal' => 'required|date',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        $transaksi = TransaksiKeuangan::create([
            'jenis' => (string) $request->input('jenis'),
            'kategori' => (string) $request->input('kategori'),
            'nominal' => $request->input('nominal'),
            'deskripsi' => $request->input('deskripsi'),
            'tanggal' => $request->input('tanggal'),
            'pembayaran_id' => null,
            'created_by' => $request->user()->id,
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Transaksi keuangan berhasil dicatat.',
            'data' => $transaksi,
        ], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $transaksi = TransaksiKeuangan::find($id);
        if (!$transaksi) {
            return response()->json([
                'status' => 'error',
                'message' => 'Transaksi keuangan tidak ditemukan.',
            ], 404);
        }

        if ($transaksi->pembayaran_id !== null) {
            return response()->json([
                'status' => 'error',
                'message' => 'Transaksi otomatis dari pembayaran tidak dapat diubah secara manual.',
            ], 409);
        }

        $validator = Validator::make($request->all(), [
            'jenis' => 'sometimes|required|in:pemasukan,pengeluaran',
            'kategori' => 'sometimes|required|in:sewa,sampah,tukang,cat,token_listrik_umum,lainnya',
            'nominal' => 'sometimes|required|numeric|gt:0',
            'deskripsi' => 'sometimes|nullable|string|max:1000',
            'tanggal' => 'sometimes|required|date',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        foreach (['jenis', 'kategori', 'nominal', 'deskripsi', 'tanggal'] as $field) {
            if ($request->has($field)) {
                $transaksi->{$field} = $request->input($field);
            }
        }

        $transaksi->save();

        return response()->json([
            'status' => 'success',
            'message' => 'Transaksi keuangan berhasil diperbarui.',
            'data' => $transaksi->fresh(),
        ], 200);
    }

    public function destroy(int $id): JsonResponse
    {
        $transaksi = TransaksiKeuangan::find($id);
        if (!$transaksi) {
            return response()->json([
                'status' => 'error',
                'message' => 'Transaksi keuangan tidak ditemukan.',
            ], 404);
        }

        if ($transaksi->pembayaran_id !== null) {
            return response()->json([
                'status' => 'error',
                'message' => 'Transaksi otomatis dari pembayaran tidak dapat dihapus secara manual.',
            ], 409);
        }

        $transaksi->delete();

        return response()->json([
            'status' => 'success',
            'message' => 'Transaksi keuangan berhasil dihapus.',
        ], 200);
    }
}
