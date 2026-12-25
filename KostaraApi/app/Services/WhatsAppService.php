<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class WhatsAppService
{
    public function normalizePhone(string $raw): string
    {
        $digits = preg_replace('/\D+/', '', $raw) ?? '';

        if ($digits === '') {
            return '';
        }

        if (str_starts_with($digits, '0')) {
            return '62' . substr($digits, 1);
        }

        if (str_starts_with($digits, '8')) {
            return '62' . $digits;
        }

        return $digits;
    }

    public function isValidIndonesianPhone(string $normalized): bool
    {
        return (bool) preg_match('/^62[0-9]{8,13}$/', $normalized);
    }

    public function buildWaMeLink(string $phone, string $message): string
    {
        $normalized = $this->normalizePhone($phone);
        return 'https://wa.me/' . $normalized . '?text=' . rawurlencode($message);
    }

    /**
     * @return array{ok: bool, mode: string, message: string, wa_link: string}
     */
    public function sendMessage(string $phone, string $message): array
    {
        $normalized = $this->normalizePhone($phone);
        $waLink = $this->buildWaMeLink($normalized, $message);
        $url = config('services.wa.url');
        $token = config('services.wa.token');

        if (!empty($url)) {
            try {
                $request = Http::timeout(10)->acceptJson();
                if (!empty($token)) {
                    $request = $request->withToken($token);
                }

                $response = $request->post($url, [
                    'target' => $normalized,
                    'message' => $message,
                ]);

                if ($response->successful()) {
                    return [
                        'ok' => true,
                        'mode' => 'gateway',
                        'message' => 'Pesan WhatsApp berhasil dikirim.',
                        'wa_link' => $waLink,
                    ];
                }

                Log::error('WA Gateway gagal merespons', [
                    'status' => $response->status(),
                    'body' => $response->body(),
                ]);

                return [
                    'ok' => false,
                    'mode' => 'gateway',
                    'message' => 'Gagal mengirim pesan via WhatsApp Gateway.',
                    'wa_link' => $waLink,
                ];
            } catch (\Throwable $e) {
                Log::error('WA Gateway exception: ' . $e->getMessage());

                return [
                    'ok' => false,
                    'mode' => 'gateway',
                    'message' => 'Koneksi ke WhatsApp Gateway bermasalah.',
                    'wa_link' => $waLink,
                ];
            }
        }

        // Mode simulasi lokal saat demo UAS tanpa gateway berbayar
        Log::info('[SIMULASI WA]', [
            'to' => $normalized,
            'message' => $message,
        ]);

        return [
            'ok' => true,
            'mode' => 'simulasi',
            'message' => 'Pesan disimulasikan di server log (storage/logs/laravel.log).',
            'wa_link' => $waLink,
        ];
    }

    /**
     * @return array{ok: bool, mode: string, message: string, wa_link: string}
     */
    public function sendOtp(string $phone, string $otp): array
    {
        $text = "Kode OTP Kostara Anda: {$otp}. Berlaku 5 menit. Jangan bagikan kode ini kepada siapa pun.";
        return $this->sendMessage($phone, $text);
    }
}
