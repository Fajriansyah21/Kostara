<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\OtpCode;
use App\Models\User;
use App\Services\WhatsAppService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;

class AuthController extends Controller
{
    public function __construct(private readonly WhatsAppService $waService)
    {
    }

    public function registerPenyewa(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'nama_lengkap' => 'required|string|max:255',
            'email' => 'nullable|email|max:255',
            'no_hp' => 'nullable|string|max:20',
            'password' => 'required|string|min:6',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        $email = $request->filled('email') ? Str::lower(trim((string) $request->input('email'))) : null;
        $noHp = null;

        if ($request->filled('no_hp')) {
            $noHp = $this->waService->normalizePhone((string) $request->input('no_hp'));
            if (!$this->waService->isValidIndonesianPhone($noHp)) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Format nomor HP/WhatsApp tidak valid (contoh: 081234567890).',
                ], 400);
            }
        }

        if (!$email && !$noHp) {
            return response()->json([
                'status' => 'error',
                'message' => 'Isi minimal email atau nomor HP untuk mendaftar.',
            ], 400);
        }

        if ($email && User::where('email', $email)->exists()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Email sudah terdaftar.',
            ], 409);
        }

        if ($noHp && User::where('no_hp', $noHp)->exists()) {
            return response()->json([
                'status' => 'error',
                'message' => 'Nomor HP sudah terdaftar.',
            ], 409);
        }

        $user = User::create([
            'nama_lengkap' => trim((string) $request->input('nama_lengkap')),
            'email' => $email,
            'no_hp' => $noHp,
            'password_hash' => Hash::make((string) $request->input('password')),
            'role' => 'penyewa',
        ]);

        $token = $user->createToken('kostara-penyewa')->plainTextToken;

        return response()->json([
            'status' => 'success',
            'message' => 'Registrasi berhasil.',
            'data' => [
                'token' => $token,
                'token_type' => 'Bearer',
                'user' => $user,
            ],
        ], 201);
    }

    public function loginPenyewa(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'email' => 'required|email',
            'password' => 'required|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        $email = Str::lower(trim((string) $request->input('email')));
        $user = User::where('email', $email)->first();

        if (!$user || empty($user->password_hash) || !Hash::check((string) $request->input('password'), $user->password_hash)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Email atau password salah.',
            ], 401);
        }

        if ($user->role !== 'penyewa') {
            return response()->json([
                'status' => 'error',
                'message' => 'Akun Admin tidak dapat login melalui Aplikasi Penyewa.',
            ], 403);
        }

        $token = $user->createToken('kostara-penyewa')->plainTextToken;

        return response()->json([
            'status' => 'success',
            'message' => 'Login berhasil.',
            'data' => [
                'token' => $token,
                'token_type' => 'Bearer',
                'user' => $user,
            ],
        ], 200);
    }

    public function requestOtp(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'no_hp' => 'required|string|max:20',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
            ], 400);
        }

        $noHp = $this->waService->normalizePhone((string) $request->input('no_hp'));
        if (!$this->waService->isValidIndonesianPhone($noHp)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Format nomor WhatsApp tidak valid (contoh: 081234567890).',
            ], 400);
        }

        // Nonaktifkan OTP lama yang belum terpakai untuk nomor ini
        OtpCode::where('no_hp', $noHp)
            ->where('is_used', false)
            ->update(['is_used' => true]);

        $otp = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);

        OtpCode::create([
            'no_hp' => $noHp,
            'kode_otp_hash' => Hash::make($otp),
            'expired_at' => now()->addMinutes(5),
            'is_used' => false,
        ]);

        $sent = $this->waService->sendOtp($noHp, $otp);

        if (!$sent['ok']) {
            return response()->json([
                'status' => 'error',
                'message' => $sent['message'],
            ], 500);
        }

        $data = [
            'no_hp' => $noHp,
            'expired_in_seconds' => 300,
            'mode' => $sent['mode'],
        ];

        // Hanya dikirim saat mode simulasi & APP_DEBUG=true untuk mempermudah pengujian lokal
        if (config('app.debug') && $sent['mode'] === 'simulasi') {
            $data['otp_debug'] = $otp;
        }

        return response()->json([
            'status' => 'success',
            'message' => 'Kode OTP telah diproses ke WhatsApp Anda.',
            'data' => $data,
        ], 200);
    }

    public function verifyOtp(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'no_hp' => 'required|string|max:20',
            'kode_otp' => 'required|digits:6',
            'nama_lengkap' => 'nullable|string|max:255',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        $noHp = $this->waService->normalizePhone((string) $request->input('no_hp'));
        if (!$this->waService->isValidIndonesianPhone($noHp)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Format nomor WhatsApp tidak valid.',
            ], 400);
        }

        $otpRecord = OtpCode::where('no_hp', $noHp)
            ->where('is_used', false)
            ->where('expired_at', '>', now())
            ->latest('id')
            ->first();

        if (!$otpRecord || !Hash::check((string) $request->input('kode_otp'), $otpRecord->kode_otp_hash)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Kode OTP tidak valid atau sudah kedaluwarsa.',
            ], 401);
        }

        $user = User::where('no_hp', $noHp)->first();

        if ($user && $user->role !== 'penyewa') {
            return response()->json([
                'status' => 'error',
                'message' => 'Akun Admin wajib login menggunakan email dan password di Aplikasi Admin.',
            ], 403);
        }

        $otpRecord->update(['is_used' => true]);

        if (!$user) {
            $nama = trim((string) $request->input('nama_lengkap', ''));
            $user = User::create([
                'nama_lengkap' => $nama !== '' ? $nama : 'Penyewa ' . substr($noHp, -4),
                'no_hp' => $noHp,
                'password_hash' => null,
                'role' => 'penyewa',
            ]);
        }

        $token = $user->createToken('kostara-penyewa')->plainTextToken;

        return response()->json([
            'status' => 'success',
            'message' => 'Verifikasi OTP berhasil.',
            'data' => [
                'token' => $token,
                'token_type' => 'Bearer',
                'user' => $user,
            ],
        ], 200);
    }

    public function loginAdmin(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'email' => 'required|email',
            'password' => 'required|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        $email = Str::lower(trim((string) $request->input('email')));
        $user = User::where('email', $email)->first();

        if (
            !$user ||
            $user->role !== 'admin' ||
            empty($user->password_hash) ||
            !Hash::check((string) $request->input('password'), $user->password_hash)
        ) {
            return response()->json([
                'status' => 'error',
                'message' => 'Email atau password admin salah.',
            ], 401);
        }

        $token = $user->createToken('kostara-admin')->plainTextToken;

        return response()->json([
            'status' => 'success',
            'message' => 'Login admin berhasil.',
            'data' => [
                'token' => $token,
                'token_type' => 'Bearer',
                'user' => $user,
            ],
        ], 200);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()?->currentAccessToken()?->delete();

        return response()->json([
            'status' => 'success',
            'message' => 'Logout berhasil.',
        ], 200);
    }

    public function profil(Request $request): JsonResponse
    {
        $user = $request->user();
        $verifikasi = $user->verifikasi;
        $user->unsetRelation('verifikasi');

        return response()->json([
            'status' => 'success',
            'data' => [
                'user' => $user,
                'verifikasi' => $verifikasi,
            ],
        ], 200);
    }

    public function updateProfil(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'nama_lengkap' => 'sometimes|required|string|max:255',
            'pekerjaan' => 'sometimes|nullable|string|max:255',
            'no_wa_darurat' => 'sometimes|nullable|string|max:20',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 400);
        }

        $user = $request->user();

        if ($request->filled('nama_lengkap')) {
            $user->nama_lengkap = trim((string) $request->input('nama_lengkap'));
            $user->save();
        }

        $verifikasi = $user->verifikasi;
        $verifikasiUpdated = false;

        if ($verifikasi && ($request->has('pekerjaan') || $request->has('no_wa_darurat'))) {
            if ($request->filled('pekerjaan')) {
                $verifikasi->pekerjaan = trim((string) $request->input('pekerjaan'));
                $verifikasiUpdated = true;
            }

            if ($request->filled('no_wa_darurat')) {
                $normalized = $this->waService->normalizePhone((string) $request->input('no_wa_darurat'));
                if (!$this->waService->isValidIndonesianPhone($normalized)) {
                    return response()->json([
                        'status' => 'error',
                        'message' => 'Format nomor WA darurat tidak valid.',
                    ], 400);
                }
                $verifikasi->no_wa_darurat = $normalized;
                $verifikasiUpdated = true;
            }

            if ($verifikasiUpdated) {
                $verifikasi->save();
            }
        }

        $user->unsetRelation('verifikasi');

        return response()->json([
            'status' => 'success',
            'message' => 'Profil berhasil diperbarui.',
            'data' => [
                'user' => $user->fresh(),
                'verifikasi' => $verifikasi?->fresh(),
                'verifikasi_updated' => $verifikasiUpdated,
            ],
        ], 200);
    }
}