<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Tagihan extends Model
{
    protected $table = 'tagihan';

    protected $fillable = [
        'kontrak_id',
        'jenis_tagihan',
        'periode',
        'nominal',
        'jatuh_tempo',
        'status_tagihan',
        'reminder_sent_at',
    ];

    protected $casts = [
        'nominal' => 'decimal:2',
        'jatuh_tempo' => 'date',
        'reminder_sent_at' => 'datetime',
    ];

    public function kontrak(): BelongsTo
    {
        return $this->belongsTo(KontrakSewa::class, 'kontrak_id');
    }

    public function pembayaran(): HasMany
    {
        return $this->hasMany(Pembayaran::class, 'tagihan_id');
    }
}