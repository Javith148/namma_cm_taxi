<?php

namespace Database\Seeders;

use App\Models\NammaFare;
use App\Models\NammaRide;
use App\Models\NammaUserRegister;
use App\Models\NammaDriverRegister;
use Illuminate\Database\Seeder;

class AdminPanelInitialSeeder extends Seeder
{
    public function run(): void
    {
        // 1. Initial Standard Coimbatore Fares
        $fares = [
            [
                'vehicle_category' => 'Auto',
                'base_fare' => 40.00,
                'per_km_rate' => 15.00,
                'min_fare' => 40.00,
                'description' => 'Affordable everyday 3-wheeler auto rides across Coimbatore',
                'is_active' => true,
            ],
            [
                'vehicle_category' => 'Mini',
                'base_fare' => 60.00,
                'per_km_rate' => 18.00,
                'min_fare' => 60.00,
                'description' => 'Comfortable compact hatchback cars for quick city commutes',
                'is_active' => true,
            ],
            [
                'vehicle_category' => 'Sedan',
                'base_fare' => 80.00,
                'per_km_rate' => 22.00,
                'min_fare' => 80.00,
                'description' => 'Spacious and premium sedans with top-rated driver partners',
                'is_active' => true,
            ],
            [
                'vehicle_category' => 'SUV',
                'base_fare' => 120.00,
                'per_km_rate' => 28.00,
                'min_fare' => 120.00,
                'description' => '6+ seater SUVs for family trips and airport transfers',
                'is_active' => true,
            ],
        ];

        foreach ($fares as $fare) {
            NammaFare::updateOrCreate(
                ['vehicle_category' => $fare['vehicle_category']],
                $fare
            );
        }

        // 2. Initial Sample Rides if empty
        if (NammaRide::count() === 0) {
            $sampleRides = [
                [
                    'booking_id' => 'BK-TN-1001',
                    'user_name' => 'Karthik Raja',
                    'user_phone' => '9876543210',
                    'driver_id' => 'DRV-TN-1',
                    'driver_name' => 'M. Senthil Kumar',
                    'driver_phone' => '9842100001',
                    'pickup_address' => 'Gandhipuram Bus Stand, Coimbatore',
                    'drop_address' => 'Brookefields Mall, RS Puram, Coimbatore',
                    'vehicle_category' => 'Auto',
                    'fare_amount' => 75.00,
                    'distance_km' => 3.8,
                    'payment_method' => 'upi',
                    'payment_status' => 'completed',
                    'status' => 'completed',
                    'created_at' => now()->subHours(2),
                ],
                [
                    'booking_id' => 'BK-TN-1002',
                    'user_name' => 'Priya Dharshini',
                    'user_phone' => '9876543211',
                    'driver_id' => 'DRV-TN-2',
                    'driver_name' => 'R. Murugan',
                    'driver_phone' => '9842100002',
                    'pickup_address' => 'PSG Tech, Peelamedu, Coimbatore',
                    'drop_address' => 'Perur Pateeswarar Temple, Perur',
                    'vehicle_category' => 'Sedan',
                    'fare_amount' => 280.00,
                    'distance_km' => 14.2,
                    'payment_method' => 'upi',
                    'payment_status' => 'completed',
                    'status' => 'completed',
                    'created_at' => now()->subHours(5),
                ],
                [
                    'booking_id' => 'BK-TN-1003',
                    'user_name' => 'Arun Kumar',
                    'user_phone' => '9876543212',
                    'driver_id' => 'DRV-TN-1',
                    'driver_name' => 'M. Senthil Kumar',
                    'driver_phone' => '9842100001',
                    'pickup_address' => 'Coimbatore International Airport',
                    'drop_address' => 'Kovai Pudur Main Road, Coimbatore',
                    'vehicle_category' => 'SUV',
                    'fare_amount' => 520.00,
                    'distance_km' => 21.5,
                    'payment_method' => 'upi',
                    'payment_status' => 'completed',
                    'status' => 'in_progress',
                    'created_at' => now()->subMinutes(25),
                ],
                [
                    'booking_id' => 'BK-TN-1004',
                    'user_name' => 'Divya R.',
                    'user_phone' => '9876543213',
                    'driver_id' => null,
                    'driver_name' => null,
                    'driver_phone' => null,
                    'pickup_address' => 'Singanallur Bus Stand, Coimbatore',
                    'drop_address' => 'Town Hall, Coimbatore',
                    'vehicle_category' => 'Mini',
                    'fare_amount' => 140.00,
                    'distance_km' => 7.1,
                    'payment_method' => 'upi',
                    'payment_status' => 'pending',
                    'status' => 'requested',
                    'created_at' => now()->subMinutes(8),
                ],
            ];

            foreach ($sampleRides as $ride) {
                NammaRide::create($ride);
            }
        }
    }
}
