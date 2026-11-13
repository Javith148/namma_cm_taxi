<?php

namespace App\Services;

use App\Models\NammaDeviceToken;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class FcmPushService
{
    /**
     * Broadcast notification to FCM topics and registered device tokens
     *
     * @param string $targetApp 'both' | 'user' | 'driver'
     * @param string $title
     * @param string $message
     * @return array
     */
    public static function broadcast(string $targetApp, string $title, string $message): array
    {
        // 1. Determine target topics
        $topics = [];
        if ($targetApp === 'both' || $targetApp === 'all') {
            $topics = ['all_devices', 'user_app', 'driver_app'];
        } elseif ($targetApp === 'user') {
            $topics = ['all_devices', 'user_app'];
        } elseif ($targetApp === 'driver') {
            $topics = ['all_devices', 'driver_app'];
        }

        // 2. Fetch registered device tokens
        $query = NammaDeviceToken::query();
        if ($targetApp === 'user') {
            $query->where('app_type', 'user');
        } elseif ($targetApp === 'driver') {
            $query->where('app_type', 'driver');
        }
        $tokens = $query->pluck('fcm_token')->filter()->unique()->values()->toArray();

        // 3. Dispatch to FCM if Server Key is configured in .env
        $serverKey = env('FCM_SERVER_KEY') ?: env('FIREBASE_SERVER_KEY');
        $fcmSuccess = false;

        if (!empty($serverKey)) {
            try {
                // Send to topics
                foreach ($topics as $topic) {
                    Http::withHeaders([
                        'Authorization' => 'key=' . $serverKey,
                        'Content-Type'  => 'application/json',
                    ])->timeout(4)->post('https://fcm.googleapis.com/fcm/send', [
                        'to' => '/topics/' . $topic,
                        'notification' => [
                            'title'        => $title,
                            'body'         => $message,
                            'sound'        => 'default',
                            'badge'        => '1',
                            'click_action' => 'FLUTTER_NOTIFICATION_CLICK',
                        ],
                        'data' => [
                            'title'        => $title,
                            'body'         => $message,
                            'target_app'   => $targetApp,
                            'click_action' => 'FLUTTER_NOTIFICATION_CLICK',
                        ],
                        'priority' => 'high',
                    ]);
                }

                // Send to direct device tokens in chunks of 500
                if (!empty($tokens)) {
                    foreach (array_chunk($tokens, 500) as $chunk) {
                        Http::withHeaders([
                            'Authorization' => 'key=' . $serverKey,
                            'Content-Type'  => 'application/json',
                        ])->timeout(5)->post('https://fcm.googleapis.com/fcm/send', [
                            'registration_ids' => $chunk,
                            'notification' => [
                                'title' => $title,
                                'body'  => $message,
                                'sound' => 'default',
                            ],
                            'data' => [
                                'title'      => $title,
                                'body'       => $message,
                                'target_app' => $targetApp,
                            ],
                            'priority' => 'high',
                        ]);
                    }
                }

                $fcmSuccess = true;
            } catch (\Throwable $e) {
                Log::warning('FCM HTTP broadcast error: ' . $e->getMessage());
            }
        }

        return [
            'fcm_dispatched' => $fcmSuccess,
            'topics'         => $topics,
            'tokens_count'   => count($tokens),
        ];
    }
}
