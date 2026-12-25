<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class FotoUnit extends Model
{
    protected $table = 'foto_unit';

    protected $fillable = [
        'unit_id',
        'file_path',
        'keterangan',
    ];

    protected $appends = [
        'file_url',
    ];

    public function getFileUrlAttribute(): string
    {
        return '/storage/' . ltrim($this->file_path, '/');
    }

    public function unit(): BelongsTo
    {
        return $this->belongsTo(UnitKontrakan::class, 'unit_id');
    }
}