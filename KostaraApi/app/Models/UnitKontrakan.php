<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class UnitKontrakan extends Model
{
    protected $table = 'unit_kontrakan';

    protected $fillable = [
        'kode_unit',
        'nama_unit',
        'harga_sewa',
        'fasilitas',
        'deskripsi',
        'status',
    ];

    protected $casts = [
        'harga_sewa' => 'decimal:2',
    ];

    public function fotos(): HasMany
    {
        return $this->hasMany(FotoUnit::class, 'unit_id');
    }

    public function kontrakSewa(): HasMany
    {
        return $this->hasMany(KontrakSewa::class, 'unit_id');
    }
}