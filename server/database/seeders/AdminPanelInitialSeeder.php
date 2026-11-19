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
    }
}
