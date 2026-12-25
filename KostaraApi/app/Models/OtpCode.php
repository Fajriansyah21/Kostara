<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class OtpCode extends Model
{
    protected $table = 'otp_codes';

    protected $fillable = [
        'no_hp',
        'kode_otp_hash',
        'expired_at',
        'is_used',
    ];

    protected $hidden = [
        'kode_otp_hash',
    ];

    protected $casts = [
        'expired_at' => 'datetime',
        'is_used' => 'boolean',
    ];
}
