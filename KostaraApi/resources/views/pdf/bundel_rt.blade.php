<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <title>Berkas Identitas Penghuni Baru - Pak RT</title>
    <style>
        body { font-family: 'DejaVu Sans', sans-serif; font-size: 11px; color: #1f2937; margin: 0; padding: 12px; }
        .header { border-bottom: 2px solid #1e3a8a; padding-bottom: 8px; margin-bottom: 14px; }
        .header h2 { margin: 0; font-size: 16px; color: #1e3a8a; }
        .header p { margin: 2px 0 0; font-size: 10px; color: #4b5563; }
        table.info { width: 100%; border-collapse: collapse; margin-bottom: 14px; }
        table.info td { padding: 4px 6px; border: 1px solid #d1d5db; vertical-align: top; }
        table.info td.label { width: 28%; background-color: #f3f4f6; font-weight: bold; }
        .doc-box { border: 1px solid #d1d5db; padding: 8px; margin-bottom: 12px; page-break-inside: avoid; }
        .doc-title { font-weight: bold; margin: 0 0 6px; color: #111827; font-size: 11px; }
        .doc-img { max-width: 100%; max-height: 280px; display: block; margin: 0 auto; }
        .doc-img-face { max-width: 240px; max-height: 240px; display: block; margin: 0 auto; }
        .footer { font-size: 9px; color: #6b7280; text-align: right; margin-top: 8px; }
    </style>
</head>
<body>
    <div class="header">
        <h2>DATA IDENTITAS PENGHUNI BARU (LAPORAN RT)</h2>
        <p>Kostara — Dicetak pada {{ $generatedAt }}</p>
    </div>

    <table class="info">
        <tr>
            <td class="label">Nama Lengkap</td>
            <td>{{ $penyewa->nama_lengkap }}</td>
            <td class="label">Unit Kontrakan</td>
            <td>{{ $unit->kode_unit }} — {{ $unit->nama_unit }}</td>
        </tr>
        <tr>
            <td class="label">NIK</td>
            <td>{{ $verif->nik }}</td>
            <td class="label">Masa Sewa</td>
            <td>{{ $kontrak->tanggal_mulai->format('d/m/Y') }} s.d. {{ $kontrak->tanggal_selesai->format('d/m/Y') }}</td>
        </tr>
        <tr>
            <td class="label">Pekerjaan</td>
            <td>{{ $verif->pekerjaan }}</td>
            <td class="label">No. HP / WA</td>
            <td>{{ $penyewa->no_hp ?? '-' }}</td>
        </tr>
        <tr>
            <td class="label">No. WA Darurat</td>
            <td>{{ $verif->no_wa_darurat }}</td>
            <td class="label">Status Kontrak</td>
            <td>{{ strtoupper(str_replace('_', ' ', $kontrak->status_kontrak)) }}</td>
        </tr>
    </table>

    <div class="doc-box">
        <p class="doc-title">1. Foto KTP</p>
        <img class="doc-img" src="{{ $ktpBase64 }}" alt="Foto KTP">
    </div>

    <div class="doc-box">
        <p class="doc-title">2. Foto Kartu Keluarga (KK)</p>
        <img class="doc-img" src="{{ $kkBase64 }}" alt="Foto KK">
    </div>

    <div class="doc-box">
        <p class="doc-title">3. Foto Wajah / Selfie</p>
        <img class="doc-img-face" src="{{ $wajahBase64 }}" alt="Foto Wajah">
    </div>

    <div class="footer">
        Dokumen ini digenerate secara otomatis oleh sistem Kostara untuk keperluan pelaporan kependudukan lingkungan RT.
    </div>
</body>
</html>