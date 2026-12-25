<?php

namespace App\Services;

use App\Models\KontrakSewa;
use App\Models\Pembayaran;
use Barryvdh\DomPDF\Facade\Pdf;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

class PdfBundleService
{
    public function generateBundelRt(KontrakSewa $kontrak): string
    {
        $kontrak->load(['user.verifikasi', 'unit']);
        $verif = $kontrak->user?->verifikasi;

        if (!$verif) {
            throw new RuntimeException('Data verifikasi identitas penyewa belum tersedia.');
        }

        $disk = Storage::disk('private');

        $toDataUri = function (?string $relativePath, string $label) use ($disk): string {
            if (empty($relativePath) || !$disk->exists($relativePath)) {
                throw new RuntimeException("Berkas {$label} tidak ditemukan di penyimpanan server.");
            }
            $mime = $disk->mimeType($relativePath) ?: 'image/jpeg';
            return 'data:' . $mime . ';base64,' . base64_encode($disk->get($relativePath));
        };

        $pdf = Pdf::loadView('pdf.bundel_rt', [
            'kontrak' => $kontrak,
            'penyewa' => $kontrak->user,
            'verif' => $verif,
            'ktpBase64' => $toDataUri($verif->foto_ktp_path, 'foto KTP'),
            'kkBase64' => $toDataUri($verif->foto_kk_path, 'foto KK'),
            'wajahBase64' => $toDataUri($verif->foto_wajah_path, 'foto wajah'),
            'generatedAt' => now()->format('d/m/Y H:i') . ' WIB',
        ])->setPaper('a4', 'portrait');

        $filename = 'bundel_rt_kontrak_' . $kontrak->id . '_' . now()->format('YmdHis') . '.pdf';
        $outputPath = 'pdf_rt/' . $filename;

        $oldPath = $kontrak->pdf_rt_path;
        $disk->put($outputPath, $pdf->output());
        $kontrak->update(['pdf_rt_path' => $outputPath]);

        if ($oldPath && $oldPath !== $outputPath && $disk->exists($oldPath)) {
            $disk->delete($oldPath);
        }

        return $outputPath;
    }

    public function generateKuitansi(Pembayaran $pembayaran): string
    {
        $pembayaran->load(['tagihan.kontrak.user', 'tagihan.kontrak.unit', 'confirmer']);
        $disk = Storage::disk('private');

        $pdf = Pdf::loadView('pdf.kuitansi', [
            'pembayaran' => $pembayaran,
            'tagihan' => $pembayaran->tagihan,
            'kontrak' => $pembayaran->tagihan->kontrak,
            'penyewa' => $pembayaran->tagihan->kontrak->user,
            'unit' => $pembayaran->tagihan->kontrak->unit,
            'admin' => $pembayaran->confirmer,
        ])->setPaper('a4', 'portrait');

        $safeNo = preg_replace('/[^A-Za-z0-9_-]/', '_', $pembayaran->nomor_kuitansi ?: 'KWT_' . $pembayaran->id);
        $filename = 'kuitansi_' . $safeNo . '.pdf';
        $outputPath = 'kuitansi/' . $filename;

        $disk->put($outputPath, $pdf->output());
        $pembayaran->update(['file_kuitansi_path' => $outputPath]);

        return $outputPath;
    }
}
