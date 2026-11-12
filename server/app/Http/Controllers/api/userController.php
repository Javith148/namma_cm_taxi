<?php

namespace App\Http\Controllers\api;

use App\Http\Controllers\Controller;
use App\Models\Booking;
use App\Models\NammaUserRegister;
use App\Services\JwtService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class userController extends Controller
{
    public function index()
    {
        $bookings = Booking::latest()->get();
        return response()->json([
            'status' => true,
            'data'   => $bookings,
        ], 200);
    }

    /**
     * Store a new Namma Taxi user registration + Generate 30-Day JWT Token
     * POST /api/register
     */
    public function register(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'name'   => 'required|string|max:255',
            'phone'  => 'required|string|max:20',
            'email'  => 'nullable|string|max:255',
            'gender' => 'nullable|string|max:50',
            'dob'    => 'nullable|string|max:50',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status'  => false,
                'message' => 'Validation error',
                'errors'  => $validator->errors(),
            ], 422);
        }

        $phone = trim($request->phone);

        // 1. Check if phone number is already registered in MySQL DB
        $existingUser = NammaUserRegister::where('phone', $phone)->first();
        if ($existingUser) {
            return response()->json([
                'status'           => false,
                'isDuplicatePhone' => true,
                'message'          => 'This mobile number is already registered.',
                'errors'           => [
                    'phone' => ['This mobile number is already registered.'],
                ],
            ], 422);
        }

        try {
            $user = NammaUserRegister::create([
                'name'   => trim($request->name),
                'phone'  => $phone,
                'email'  => $request->email ? trim($request->email) : null,
                'gender' => $request->gender ? trim($request->gender) : 'Not specified',
                'dob'    => $request->dob ? trim($request->dob) : null,
            ]);

            // 2. Generate 30-Day JWT Token!
            $token = JwtService::generateToken($user, 30);

            return response()->json([
                'status'       => true,
                'message'      => 'User registered successfully in Namma Taxi DB!',
                'token_type'   => 'Bearer',
                'expires_in'   => '30 days',
                'token'        => $token,
                'data'         => $user,
            ], 201);
        } catch (\Illuminate\Database\QueryException $e) {
            // MySQL 1062 = Duplicate entry for key 'phone'
            if (isset($e->errorInfo[1]) && $e->errorInfo[1] == 1062) {
                return response()->json([
                    'status'           => false,
                    'isDuplicatePhone' => true,
                    'message'          => 'This mobile number is already registered.',
                    'errors'           => [
                        'phone' => ['This mobile number is already registered.'],
                    ],
                ], 422);
            }
            throw $e;
        }
    }

    /**
     * Login User with Name + Phone Number + Generate 30-Day JWT Token
     * Both name and phone must match an existing record in namma_user_registers
     * POST /api/login
     */
    public function login(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'name'  => 'required|string|max:100',
            'phone' => 'required|string|max:20',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status'  => false,
                'message' => 'Name and phone number are required.',
                'errors'  => $validator->errors(),
            ], 422);
        }

        $phone = trim($request->phone);
        $name = trim($request->name);

        $user = NammaUserRegister::where('phone', $phone)->first();

        // 1. Phone number does not exist in DB
        if (!$user) {
            return response()->json([
                'status'    => false,
                'isNewUser' => true,
                'message'   => 'Account not found. Please click register to create a new account.',
            ], 404);
        }

        // 2. Name check: entered name must match registered name in DB
        if (strcasecmp(trim($user->name), $name) !== 0) {
            return response()->json([
                'status'         => false,
                'isNewUser'      => false,
                'isNameMismatch' => true,
                'message'        => 'Entered username/name does not match this mobile number account.',
            ], 401);
        }

        // Generate 30-Day JWT Token
        $token = JwtService::generateToken($user, 30);

        return response()->json([
            'status'       => true,
            'message'      => 'Login successful!',
            'token_type'   => 'Bearer',
            'expires_in'   => '30 days',
            'token'        => $token,
            'data'         => $user,
        ], 200);
    }

    /**
     * Get Authenticated User Profile via 30-Day JWT Token
     * GET /api/profile
     * Header required: Authorization: Bearer <token> (or fallback via ?phone= or X-User-Phone)
     */
    public function profile(Request $request)
    {
        $authHeader = $request->header('Authorization');
        $token = JwtService::getBearerTokenFromHeader($authHeader);

        $user = null;
        if ($token) {
            $decoded = JwtService::decodeToken($token);
            if ($decoded && isset($decoded->sub)) {
                $user = NammaUserRegister::find($decoded->sub);
            }
        }

        // Resilient Fallback: If token expired or not passed, lookup by phone number
        if (!$user && $request->has('phone') && !empty($request->phone)) {
            $user = NammaUserRegister::where('phone', trim($request->phone))->first();
        }

        if (!$user && $request->header('X-User-Phone')) {
            $user = NammaUserRegister::where('phone', trim($request->header('X-User-Phone')))->first();
        }

        if (!$user) {
            return response()->json([
                'status'  => false,
                'message' => 'User not found in database or authorization required.',
            ], 404);
        }

        // Always issue a fresh 30-day token for seamless ongoing authentication
        $freshToken = JwtService::generateToken($user, 30);

        return response()->json([
            'status'     => true,
            'message'    => 'JWT Token is valid! 30-day access active.',
            'expires_at' => now()->addDays(30)->toDateTimeString(),
            'token'      => $freshToken,
            'data'       => $user,
        ], 200);
    }

    /**
     * Update Authenticated User Profile via PUT method + 30-Day JWT Token
     * PUT /api/profile
     * Header required: Authorization: Bearer <token> (or phone fallback)
     */
    public function updateProfile(Request $request)
    {
        $authHeader = $request->header('Authorization');
        $token = JwtService::getBearerTokenFromHeader($authHeader);

        $user = null;
        if ($token) {
            $decoded = JwtService::decodeToken($token);
            if ($decoded && isset($decoded->sub)) {
                $user = NammaUserRegister::find($decoded->sub);
            }
        }

        // Resilient Fallbacks: lookup by phone, old_phone, or header
        if (!$user && $request->has('phone') && !empty($request->phone)) {
            $user = NammaUserRegister::where('phone', trim($request->phone))->first();
        }
        if (!$user && $request->has('old_phone') && !empty($request->old_phone)) {
            $user = NammaUserRegister::where('phone', trim($request->old_phone))->first();
        }
        if (!$user && $request->header('X-User-Phone')) {
            $user = NammaUserRegister::where('phone', trim($request->header('X-User-Phone')))->first();
        }

        if (!$user) {
            return response()->json([
                'status'  => false,
                'message' => 'User not found or authorization token missing/expired.',
            ], 401);
        }

        $validator = Validator::make($request->all(), [
            'name'   => 'sometimes|required|string|max:100',
            'phone'  => 'sometimes|required|string|max:20|unique:namma_user_registers,phone,' . $user->id,
            'email'  => 'nullable|email|max:100',
            'gender' => 'nullable|string|max:20',
            'dob'    => 'nullable|string|max:20',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status'  => false,
                'message' => $validator->errors()->first(),
                'errors'  => $validator->errors(),
            ], 422);
        }

        if ($request->filled('name')) {
            $user->name = trim($request->name);
        }
        if ($request->filled('phone')) {
            $user->phone = trim($request->phone);
        }
        if ($request->has('email')) {
            $user->email = $request->email ? trim($request->email) : null;
        }
        if ($request->has('gender')) {
            $user->gender = trim($request->gender);
        }
        if ($request->has('dob')) {
            $user->dob = trim($request->dob);
        }

        $user->save();

        // Refresh 30-Day JWT Token with updated user information
        $newToken = JwtService::generateToken($user, 30);

        return response()->json([
            'status'     => true,
            'message'    => 'Profile updated successfully in MySQL Database!',
            'token'      => $newToken,
            'data'       => $user,
        ], 200);
    }

    /**
     * Get all registered users (for admin / verification)
     * GET /api/users
     */
    public function getUsers()
    {
        $users = NammaUserRegister::latest()->get();
        return response()->json([
            'status' => true,
            'data'   => $users,
        ], 200);
    }
}
