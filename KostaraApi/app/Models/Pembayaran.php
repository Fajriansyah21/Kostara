<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Pembayaran extends Model
{
    protected $table = 'pembayaran';

    protected $fillable = [
        'tagihan_id',
        'metode_bayar',
        'nominal_bayar',
        'bukti_transfer_path',
        'status_konfirmasi',
        'nomor_kuitansi',
        'file_kuitansi_path',
        'tanggal_bayar',
        'confirmed_by',
        'confirmed_at',
    ];

    protected $casts = [
        'nominal_bayar' => 'decimal:2',
        'tanggal_bayar' => 'datetime',
        'confirmed_at' => 'datetime',
    ];

    public function tagihan(): BelongsTo
    {
        return $this->belongsTo(Tagihan::class, 'tagihan_id');
    }

    public function confirmer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'confirmed_by');
    }

    public function transaksiKeuangan(): HasOne
    {
        return $this->hasOne(TransaksiKeuangan::class, 'pembayaran_id');
    }
}