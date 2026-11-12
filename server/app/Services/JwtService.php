<?php

namespace App\Services;

use App\Models\NammaUserRegister;
use App\Models\NammaDriverRegister;
use App\Models\NammaAdmin;
use Firebase\JWT\JWT;
use Firebase\JWT\Key;
use Exception;

class JwtService
{
    /**
     * Secret key used for signing JWT tokens
     */
    public static function getSecretKey(): string
    {
        $key = env('JWT_SECRET', config('app.key', 'namma_taxi_jwt_secret_key_2026'));
        // If key has base64: prefix, decode it
        if (str_starts_with($key, 'base64:')) {
            $decoded = base64_decode(substr($key, 7));
            if ($decoded !== false) {
                return $decoded;
            }
        }
        return $key;
    }

    /**
     * Generate a 30-day JWT token for a user
     * 30 days = 30 * 24 * 60 * 60 = 2,592,000 seconds
     */
    public static function generateToken(NammaUserRegister $user, int $days = 30): string
    {
        $issuedAt = time();
        $expireAt = $issuedAt + ($days * 24 * 60 * 60); // Exactly 30 days!

        $payload = [
            'iss'        => config('app.url', 'http://127.0.0.1:8000'), // Issuer
            'sub'        => $user->id,                                  // Subject (User ID)
            'name'       => $user->name,
            'phone'      => $user->phone,
            'email'      => $user->email,
            'gender'     => $user->gender,
            'iat'        => $issuedAt,                                  // Issued at
            'exp'        => $expireAt,                                  // Expiration (30 Days)
            'expires_in' => $days * 24 * 60 * 60,                       // Seconds (2592000)
        ];

        return JWT::encode($payload, self::getSecretKey(), 'HS256');
    }

    /**
     * Generate a 30-day JWT token for a driver partner
     */
    public static function generateDriverToken(NammaDriverRegister $driver, int $days = 30): string
    {
        $issuedAt = time();
        $expireAt = $issuedAt + ($days * 24 * 60 * 60);

        $payload = [
            'iss'        => config('app.url', 'http://127.0.0.1:8000'),
            'sub'        => $driver->id,
            'role'       => 'driver',
            'driver_id'  => $driver->driver_id,
            'name'       => $driver->name,
            'phone'      => $driver->phone,
            'vehicle'    => $driver->vehicle_number,
            'iat'        => $issuedAt,
            'exp'        => $expireAt,
            'expires_in' => $days * 24 * 60 * 60,
        ];

        return JWT::encode($payload, self::getSecretKey(), 'HS256');
    }

    /**
     * Generate a 2-day JWT token for an admin
     * 2 days = 2 * 24 * 60 * 60 = 172,800 seconds
     */
    public static function generateAdminToken(NammaAdmin $admin, int $days = 2): string
    {
        $issuedAt = time();
        $expireAt = $issuedAt + ($days * 24 * 60 * 60);

        $payload = [
            'iss'        => config('app.url', 'http://127.0.0.1:8000'),
            'sub'        => $admin->id,
            'role'       => $admin->role ?? 'admin',
            'name'       => $admin->name,
            'email'      => $admin->email,
            'iat'        => $issuedAt,
            'exp'        => $expireAt,
            'expires_in' => $days * 24 * 60 * 60,
        ];

        return JWT::encode($payload, self::getSecretKey(), 'HS256');
    }

    /**
     * Decode and verify a JWT token
     * Returns decoded payload object or null if invalid/expired
     */
    public static function decodeToken(string $token): ?object
    {
        try {
            return JWT::decode($token, new Key(self::getSecretKey(), 'HS256'));
        } catch (Exception $e) {
            return null;
        }
    }

    /**
     * Extract Bearer token from Request Authorization Header
     */
    public static function getBearerTokenFromHeader(?string $header): ?string
    {
        if ($header && preg_match('/Bearer\s+(\S+)/i', $header, $matches)) {
            return $matches[1];
        }
        return null;
    }
}
