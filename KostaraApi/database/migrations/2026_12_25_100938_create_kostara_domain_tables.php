<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('otp_codes', function (Blueprint $table) {
            $table->id();
            $table->string('no_hp', 20)->index();
            $table->string('kode_otp_hash');
            $table->timestamp('expired_at');
            $table->boolean('is_used')->default(false);
            $table->timestamps();
        });

        Schema::create('unit_kontrakan', function (Blueprint $table) {
            $table->id();
            $table->string('kode_unit', 30)->unique();
            $table->string('nama_unit');
            $table->decimal('harga_sewa', 12, 2);
            $table->text('fasilitas')->nullable();
            $table->text('deskripsi')->nullable();
            $table->enum('status', ['kosong', 'dipesan', 'terisi', 'perbaikan'])->default('kosong');
            $table->timestamps();
        });

        Schema::create('foto_unit', function (Blueprint $table) {
            $table->id();
            $table->foreignId('unit_id')->constrained('unit_kontrakan')->cascadeOnDelete();
            $table->string('file_path');
            $table->string('keterangan')->nullable();
            $table->timestamps();
        });

        Schema::create('verifikasi_penyewa', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained('users')->cascadeOnDelete();
            $table->string('nik', 16)->unique();
            $table->string('foto_ktp_path');
            $table->string('foto_kk_path');
            $table->string('foto_wajah_path');
            $table->string('pekerjaan');
            $table->string('no_wa_darurat', 20);
            $table->enum('status_verifikasi', ['belum_lengkap', 'menunggu', 'disetujui', 'ditolak'])->default('menunggu');
            $table->text('catatan_revisi')->nullable();
            $table->timestamp('verified_at')->nullable();
            $table->timestamps();
        });

        Schema::create('kontrak_sewa', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained('users');
            $table->foreignId('unit_id')->constrained('unit_kontrakan');
            $table->date('tanggal_mulai');
            $table->date('tanggal_selesai');
            $table->decimal('harga_kesepakatan', 12, 2);
            $table->enum('skema_bayar', ['lunas', 'cicil']);
            $table->string('dokumen_perjanjian_path')->nullable();
            $table->string('pdf_rt_path')->nullable();
            $table->enum('status_kontrak', ['menunggu_bayar', 'aktif', 'menunggak', 'selesai', 'dibatalkan'])->default('menunggu_bayar');
            $table->timestamps();
        });

        Schema::create('tagihan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('kontrak_id')->constrained('kontrak_sewa')->cascadeOnDelete();
            $table->enum('jenis_tagihan', ['sewa_lunas', 'cicilan_sewa', 'sampah']);
            $table->string('periode', 7); // Format YYYY-MM
            $table->decimal('nominal', 12, 2);
            $table->date('jatuh_tempo');
            $table->enum('status_tagihan', ['belum_bayar', 'menunggu_konfirmasi', 'lunas', 'terlambat'])->default('belum_bayar');
            $table->timestamp('reminder_sent_at')->nullable();
            $table->timestamps();
        });

        Schema::create('pembayaran', function (Blueprint $table) {
            $table->id();
            $table->foreignId('tagihan_id')->constrained('tagihan')->cascadeOnDelete();
            $table->enum('metode_bayar', ['cash', 'transfer']);
            $table->decimal('nominal_bayar', 12, 2);
            $table->string('bukti_transfer_path')->nullable();
            $table->enum('status_konfirmasi', ['menunggu', 'disetujui', 'ditolak'])->default('menunggu');
            $table->string('nomor_kuitansi', 50)->nullable()->unique();
            $table->string('file_kuitansi_path')->nullable();
            $table->timestamp('tanggal_bayar')->useCurrent();
            $table->foreignId('confirmed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('confirmed_at')->nullable();
            $table->timestamps();
        });

        Schema::create('transaksi_keuangan', function (Blueprint $table) {
            $table->id();
            $table->enum('jenis', ['pemasukan', 'pengeluaran']);
            $table->enum('kategori', ['sewa', 'sampah', 'tukang', 'cat', 'token_listrik_umum', 'lainnya']);
            $table->decimal('nominal', 12, 2);
            $table->text('deskripsi')->nullable();
            $table->date('tanggal');
            $table->foreignId('pembayaran_id')->nullable()->constrained('pembayaran')->nullOnDelete();
            $table->foreignId('created_by')->constrained('users');
            $table->timestamps();
        });

        Schema::create('laporan_kerusakan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('kontrak_id')->constrained('kontrak_sewa')->cascadeOnDelete();
            $table->string('judul');
            $table->text('deskripsi');
            $table->string('foto_kerusakan_path')->nullable();
            $table->enum('status', ['menunggu', 'diproses', 'selesai'])->default('menunggu');
            $table->text('catatan_admin')->nullable();
            $table->timestamps();
        });

        Schema::create('pengumuman', function (Blueprint $table) {
            $table->id();
            $table->string('judul');
            $table->text('isi');
            $table->foreignId('created_by')->constrained('users');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('pengumuman');
        Schema::dropIfExists('laporan_kerusakan');
        Schema::dropIfExists('transaksi_keuangan');
        Schema::dropIfExists('pembayaran');
        Schema::dropIfExists('tagihan');
        Schema::dropIfExists('kontrak_sewa');
        Schema::dropIfExists('verifikasi_penyewa');
        Schema::dropIfExists('foto_unit');
        Schema::dropIfExists('unit_kontrakan');
        Schema::dropIfExists('otp_codes');
    }
};
