<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class AdminUserSeeder extends Seeder
{
    public function run(): void
    {
        User::firstOrCreate(
            ['email' => 'admin@kostara.local'],
            [
                'nama_lengkap' => 'Pemilik Kostara',
                'no_hp' => '6281200000001',
                'password_hash' => Hash::make('Admin12345!'), // Ubah sebelum produksi
                'role' => 'admin',
            ]
        );
    }
}