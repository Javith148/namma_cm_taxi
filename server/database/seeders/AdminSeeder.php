<?php

namespace Database\Seeders;

use App\Models\NammaAdmin;
use App\Models\NammaPromotion;
use App\Models\NammaRide;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class AdminSeeder extends Seeder
{
    public function run(): void
    {
        // 1. Super Admin
        NammaAdmin::updateOrCreate(
            ['email' => 'admin@nammataxi.com'],
            [
                'name' => 'Super Administrator',
                'phone' => '9842100000',
                'password' => Hash::make('admin123'),
                'role' => 'super_admin',
                'status' => 'active',
            ]
        );

        // 2. Secondary Operations Admin
        NammaAdmin::updateOrCreate(
            ['email' => 'ops@nammataxi.com'],
            [
                'name' => 'Operations Manager',
                'phone' => '9842100001',
                'password' => Hash::make('ops123'),
                'role' => 'admin',
                'status' => 'active',
            ]
        );

        // 3. Sample Promotions
        $promos = [
            [
                'promo_code' => 'NAMMA50',
                'title' => 'Flat 50% Off on First 3 Rides',
                'description' => 'Get up to ₹50 off on auto and cab rides across Coimbatore city',
                'discount_percent' => 50.00,
                'max_discount' => 50.00,
                'valid_until' => now()->addMonths(2)->toDateString(),
                'applicable_app' => 'user_app',
                'is_active' => true,
            ],
            [
                'promo_code' => 'KOVAI20',
                'title' => '20% Off Airport & Railway Trips',
                'description' => 'Special discount for airport pickup and railway station drops in Coimbatore',
                'discount_percent' => 20.00,
                'max_discount' => 100.00,
                'valid_until' => now()->addMonths(1)->toDateString(),
                'applicable_app' => 'user_app',
                'is_active' => true,
            ],
            [
                'promo_code' => 'DRIVERZERO',
                'title' => '0% Commission Weekend for Drivers',
                'description' => 'Earn 100% of your trip fare this Saturday and Sunday with zero platform cut',
                'discount_percent' => 100.00,
                'max_discount' => 0.00,
                'valid_until' => now()->addWeeks(2)->toDateString(),
                'applicable_app' => 'driver_app',
                'is_active' => true,
            ],
        ];

        foreach ($promos as $promo) {
            NammaPromotion::updateOrCreate(
                ['promo_code' => $promo['promo_code']],
                $promo
            );
        }

        // 4. Ensure OTPs in existing rides
        $rides = NammaRide::whereNull('otp')->orWhere('otp', '')->get();
        foreach ($rides as $ride) {
            $ride->otp = (string) rand(1000, 9999);
            $ride->save();
        }
    }
}
