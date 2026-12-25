<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class KontrakSewa extends Model
{
    protected $table = 'kontrak_sewa';

    protected $fillable = [
        'user_id',
        'unit_id',
        'tanggal_mulai',
        'tanggal_selesai',
        'harga_kesepakatan',
        'skema_bayar',
        'dokumen_perjanjian_path',
        'pdf_rt_path',
        'status_kontrak',
    ];

    protected $casts = [
        'tanggal_mulai' => 'date',
        'tanggal_selesai' => 'date',
        'harga_kesepakatan' => 'decimal:2',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function unit(): BelongsTo
    {
        return $this->belongsTo(UnitKontrakan::class, 'unit_id');
    }

    public function tagihan(): HasMany
    {
        return $this->hasMany(Tagihan::class, 'kontrak_id');
    }

    public function laporanKerusakan(): HasMany
    {
        return $this->hasMany(LaporanKerusakan::class, 'kontrak_id');
    }
}