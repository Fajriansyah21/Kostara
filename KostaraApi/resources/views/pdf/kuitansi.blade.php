<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <title>Kuitansi {{ $pembayaran->nomor_kuitansi }}</title>
    <style>
        body { font-family: 'DejaVu Sans', sans-serif; font-size: 12px; color: #1f2937; padding: 20px; }
        .card { border: 2px solid #1e3a8a; padding: 18px; }
        .header { border-bottom: 1px solid #cbd5e1; padding-bottom: 10px; margin-bottom: 14px; }
        .header h1 { margin: 0; font-size: 18px; color: #1e3a8a; }
        .header p { margin: 3px 0 0; font-size: 11px; color: #4b5563; }
        table.detail { width: 100%; border-collapse: collapse; margin-bottom: 16px; }
        table.detail td { padding: 6px 8px; border-bottom: 1px solid #e5e7eb; }
        table.detail td.label { width: 35%; font-weight: bold; color: #374151; }
        .total-box { background-color: #eff6ff; border: 1px solid #bfdbfe; padding: 12px; font-size: 15px; font-weight: bold; color: #1e3a8a; margin-bottom: 18px; }
        .badge { display: inline-block; background-color: #dcfce7; color: #166534; padding: 3px 10px; font-size: 10px; font-weight: bold; border: 1px solid #86efac; }
        table.sign { width: 100%; margin-top: 24px; }
        table.sign td { width: 50%; text-align: center; vertical-align: bottom; font-size: 11px; }
        .sign-space { height: 52px; }
    </style>
</head>
<body>
    <div class="card">
        <div class="header">
            <h1>KUITANSI PEMBAYARAN DIGITAL — KOSTARA</h1>
            <p>Nomor Kuitansi: <strong>{{ $pembayaran->nomor_kuitansi }}</strong></p>
        </div>

        <table class="detail">
            <tr>
                <td class="label">Sudah Diterima Dari</td>
                <td>{{ $penyewa->nama_lengkap }} ({{ $penyewa->no_hp ?? $penyewa->email ?? '-' }})</td>
            </tr>
            <tr>
                <td class="label">Unit Kontrakan</td>
                <td>{{ $unit->kode_unit }} — {{ $unit->nama_unit }}</td>
            </tr>
            <tr>
                <td class="label">Untuk Pembayaran</td>
                <td>{{ strtoupper(str_replace('_', ' ', $tagihan->jenis_tagihan)) }} — Periode {{ $tagihan->periode }}</td>
            </tr>
            <tr>
                <td class="label">Metode Pembayaran</td>
                <td>{{ strtoupper($pembayaran->metode_bayar) }}</td>
            </tr>
            <tr>
                <td class="label">Tanggal Bayar</td>
                <td>{{ $pembayaran->tanggal_bayar?->format('d/m/Y H:i') ?? '-' }} WIB</td>
            </tr>
            <tr>
                <td class="label">Tanggal Konfirmasi</td>
                <td>{{ $pembayaran->confirmed_at?->format('d/m/Y H:i') ?? '-' }} WIB</td>
            </tr>
            <tr>
                <td class="label">Status</td>
                <td><span class="badge">LUNAS / TERKONFIRMASI</span></td>
            </tr>
        </table>

        <div class="total-box">
            Nominal Diterima: Rp {{ number_format((float) $pembayaran->nominal_bayar, 0, ',', '.') }}
        </div>

        <table class="sign">
            <tr>
                <td>
                    Penyewa,
                    <div class="sign-space"></div>
                    <strong>{{ $penyewa->nama_lengkap }}</strong>
                </td>
                <td>
                    Pengelola Kostara,
                    <div class="sign-space"></div>
                    <strong>{{ $admin?->nama_lengkap ?? 'Admin Kostara' }}</strong>
                </td>
            </tr>
        </table>
    </div>
</body>
</html>