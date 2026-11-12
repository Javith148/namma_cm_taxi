<?php

namespace App\Http\Middleware;

use App\Models\NammaUserRegister;
use App\Services\JwtService;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class JwtMiddleware
{
    /**
     * Handle an incoming request with 30-day JWT Bearer Token validation
     */
    public function handle(Request $request, Closure $next): Response
    {
        $authHeader = $request->header('Authorization');
        $token = JwtService::getBearerTokenFromHeader($authHeader);

        if (!$token) {
            return response()->json([
                'status'  => false,
                'message' => 'Authorization token not provided. Please pass Bearer <token> in Authorization header.',
            ], 401);
        }

        $decoded = JwtService::decodeToken($token);

        if (!$decoded) {
            return response()->json([
                'status'  => false,
                'message' => 'Invalid or expired JWT token (30 days expired). Please login again.',
            ], 401);
        }

        // Fetch user from DB if needed
        $user = NammaUserRegister::find($decoded->sub);
        if (!$user) {
            return response()->json([
                'status'  => false,
                'message' => 'User belonging to this token no longer exists in database.',
            ], 401);
        }

        // Attach authenticated user to request
        $request->attributes->set('jwt_user', $user);
        $request->attributes->set('jwt_payload', $decoded);

        return $next($request);
    }
}
