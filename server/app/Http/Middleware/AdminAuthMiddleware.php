<?php

namespace App\Http\Middleware;

use App\Models\NammaAdmin;
use App\Services\JwtService;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\View;
use Symfony\Component\HttpFoundation\Response;

class AdminAuthMiddleware
{
    /**
     * Ensure an authenticated, active admin exists before allowing access to /admin routes.
     */
    public function handle(Request $request, Closure $next): Response
    {
        $admin = null;

        $adminId = session('admin_id');
        if ($adminId) {
            $candidate = NammaAdmin::find($adminId);
            if ($candidate && $candidate->status === 'active') {
                $admin = $candidate;
            }
        }

        if (!$admin) {
            $token = $request->cookie('admin_token');
            if ($token) {
                $decoded = JwtService::decodeToken($token);
                if ($decoded && isset($decoded->sub)) {
                    $candidate = NammaAdmin::where('id', $decoded->sub)
                        ->where('status', 'active')
                        ->where('jwt_token', $token)
                        ->first();
                    if ($candidate) {
                        $admin = $candidate;
                        session(['admin_id' => $admin->id]);
                        if ($request->cookie('admin_stay_login') === '1') {
                            session(['admin_stay_login' => true]);
                        }
                    }
                }
            }
        }

        if (!$admin) {
            session()->forget(['admin_id', 'admin_stay_login', 'just_logged_in']);
            return redirect('/login')
                ->withoutCookie('admin_token')
                ->withoutCookie('admin_stay_login')
                ->with('error', 'Please sign in to access the admin panel.');
        }

        if (!session('admin_stay_login') && $request->cookie('admin_stay_login') !== '1') {
            config(['session.expire_on_close' => true]);
        }

        $request->attributes->set('currentAdmin', $admin);
        View::share('currentAdmin', $admin);

        return $next($request);
    }
}
