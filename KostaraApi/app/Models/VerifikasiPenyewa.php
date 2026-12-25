<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class VerifikasiPenyewa extends Model
{
    protected $table = 'verifikasi_penyewa';

    protected $fillable = [
        'user_id',
        'nik',
        'foto_ktp_path',
        'foto_kk_path',
        'foto_wajah_path',
        'pekerjaan',
        'no_wa_darurat',
        'status_verifikasi',
        'catatan_revisi',
        'verified_at',
    ];

    protected $casts = [
        'verified_at' => 'datetime',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }
}