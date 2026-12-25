<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\DashboardKeuanganController;
use App\Http\Controllers\Api\KomplainController;
use App\Http\Controllers\Api\KontrakController;
use App\Http\Controllers\Api\PengumumanController;
use App\Http\Controllers\Api\PrivateFileController;
use App\Http\Controllers\Api\TagihanPembayaranController;
use App\Http\Controllers\Api\UnitController;
use App\Http\Controllers\Api\VerifikasiController;
use Illuminate\Support\Facades\Route;

// Publik — Autentikasi & Katalog Unit (tanpa registrasi mandiri untuk Admin)
Route::post('/auth/register', [AuthController::class, 'registerPenyewa']);
Route::post('/auth/login', [AuthController::class, 'loginPenyewa']);
Route::post('/auth/otp/request', [AuthController::class, 'requestOtp']);
Route::post('/auth/otp/verify', [AuthController::class, 'verifyOtp']);
Route::post('/admin/login', [AuthController::class, 'loginAdmin']);

Route::get('/units', [UnitController::class, 'index']);
Route::get('/units/{id}', [UnitController::class, 'show']);

// Terautentikasi (Admin & Penyewa)
Route::middleware('auth:sanctum')->group(function () {
    Route::post('/auth/logout', [AuthController::class, 'logout']);
    Route::get('/profil', [AuthController::class, 'profil']);
    Route::get('/pengumuman', [PengumumanController::class, 'index']);
    Route::get('/files/private/{jenis}/{filename}', [PrivateFileController::class, 'show'])
        ->where('filename', '[A-Za-z0-9._-]+');
    Route::get('/pembayaran/{id}/kuitansi', [TagihanPembayaranController::class, 'kuitansi']);

    // Khusus Penyewa
    Route::middleware('role:penyewa')->group(function () {
        Route::put('/profil', [AuthController::class, 'updateProfil']);

        Route::post('/verifikasi', [VerifikasiController::class, 'store']);
        Route::get('/verifikasi/saya', [VerifikasiController::class, 'saya']);

        Route::post('/kontrak', [KontrakController::class, 'store']);
        Route::get('/kontrak/saya', [KontrakController::class, 'saya']);

        Route::get('/tagihan/saya', [TagihanPembayaranController::class, 'tagihanSaya']);
        Route::post('/pembayaran', [TagihanPembayaranController::class, 'storePembayaran']);

        Route::get('/komplain/saya', [KomplainController::class, 'saya']);
        Route::post('/komplain', [KomplainController::class, 'store']);
    });

    // Khusus Admin (Pemilik)
    Route::middleware('role:admin')->prefix('admin')->group(function () {
        Route::get('/dashboard', [DashboardKeuanganController::class, 'dashboard']);

        Route::post('/units', [UnitController::class, 'store']);
        Route::put('/units/{id}', [UnitController::class, 'update']);
        Route::delete('/units/{id}', [UnitController::class, 'destroy']);
        Route::post('/units/{id}/foto', [UnitController::class, 'uploadFoto']);
        Route::delete('/units/{id}/foto/{fotoId}', [UnitController::class, 'deleteFoto']);

        Route::get('/verifikasi', [VerifikasiController::class, 'adminIndex']);
        Route::put('/verifikasi/{id}', [VerifikasiController::class, 'updateStatus']);

        Route::get('/kontrak', [KontrakController::class, 'adminIndex']);
        Route::put('/kontrak/{id}/perjanjian', [KontrakController::class, 'uploadPerjanjian']);
        Route::post('/kontrak/{id}/pdf-rt', [KontrakController::class, 'generatePdfRt']);

        Route::get('/tagihan', [TagihanPembayaranController::class, 'adminIndex']);
        Route::post('/tagihan/generate-sampah', [TagihanPembayaranController::class, 'generateSampah']);
        Route::post('/tagihan/{id}/remind-wa', [TagihanPembayaranController::class, 'remindWa']);
        Route::put('/pembayaran/{id}/konfirmasi', [TagihanPembayaranController::class, 'konfirmasi']);

        Route::get('/keuangan', [DashboardKeuanganController::class, 'index']);
        Route::post('/keuangan', [DashboardKeuanganController::class, 'store']);
        Route::put('/keuangan/{id}', [DashboardKeuanganController::class, 'update']);
        Route::delete('/keuangan/{id}', [DashboardKeuanganController::class, 'destroy']);

        Route::get('/komplain', [KomplainController::class, 'adminIndex']);
        Route::put('/komplain/{id}/status', [KomplainController::class, 'updateStatus']);

        Route::post('/pengumuman', [PengumumanController::class, 'store']);
        Route::put('/pengumuman/{id}', [PengumumanController::class, 'update']);
        Route::delete('/pengumuman/{id}', [PengumumanController::class, 'destroy']);
    });
});