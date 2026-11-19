<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        if (!Schema::hasTable('namma_rental_fares')) {
            Schema::create('namma_rental_fares', function (Blueprint $table) {
                $table->id();
                $table->string('car_id')->unique(); // rent_hatchback, rent_sedan, rent_suv, rent_luxury
                $table->string('name');
                $table->string('name_ta')->nullable();
                $table->string('category')->default('City / Rental');
                $table->string('car_model');
                $table->decimal('daily_price', 10, 2)->default(1200.00);
                $table->string('capacity')->default('4 Seats • 2 Bags');
                $table->string('tag')->nullable();
                $table->string('driver_name')->default('Karthik Raja');
                $table->string('vehicle_number')->default('TN 38 BR 2489');
                $table->string('driver_phone')->default('+919840123457');
                $table->boolean('is_active')->default(true);
                $table->timestamps();
            });

            // Initial Seed with standard Rental Cars
            DB::table('namma_rental_fares')->insert([
                [
                    'car_id'         => 'rent_hatchback',
                    'name'           => 'Hatchback AC',
                    'name_ta'        => 'ஹேட்ச்பேக் AC',
                    'category'       => 'Mini / City',
                    'car_model'      => 'Maruti WagonR / Swift AC',
                    'daily_price'    => 1200.00,
                    'capacity'       => '4 Seats • 2 Bags',
                    'tag'            => 'Budget Friendly',
                    'driver_name'    => 'Karthik Raja',
                    'vehicle_number' => 'TN 38 BR 2489',
                    'driver_phone'   => '+919840123457',
                    'is_active'      => true,
                    'created_at'     => now(),
                    'updated_at'     => now(),
                ],
                [
                    'car_id'         => 'rent_sedan',
                    'name'           => 'Prime Sedan AC',
                    'name_ta'        => 'பிரைம் செடான் AC',
                    'category'       => 'Sedan / Comfort',
                    'car_model'      => 'Maruti Dzire / Toyota Etios AC',
                    'daily_price'    => 1600.00,
                    'capacity'       => '4 Seats • 3 Bags • Boot Space',
                    'tag'            => 'Most Popular',
                    'driver_name'    => 'Suresh Kumar',
                    'vehicle_number' => 'TN 09 BK 4521',
                    'driver_phone'   => '+919840123456',
                    'is_active'      => true,
                    'created_at'     => now(),
                    'updated_at'     => now(),
                ],
                [
                    'car_id'         => 'rent_suv',
                    'name'           => 'Prime SUV AC',
                    'name_ta'        => 'பிரைம் SUV AC',
                    'category'       => 'SUV / Family Outing',
                    'car_model'      => 'Toyota Innova / Maruti Ertiga AC',
                    'daily_price'    => 2400.00,
                    'capacity'       => '6-7 Seats • 4 Bags • Extra Space',
                    'tag'            => 'Family Favorite',
                    'driver_name'    => 'Muthu Vel',
                    'vehicle_number' => 'TN 11 CR 8731',
                    'driver_phone'   => '+919840123458',
                    'is_active'      => true,
                    'created_at'     => now(),
                    'updated_at'     => now(),
                ],
                [
                    'car_id'         => 'rent_luxury',
                    'name'           => 'Innova Crysta Luxury',
                    'name_ta'        => 'இன்னோவா கிரிஸ்டா லக்ஸரி',
                    'category'       => 'Luxury / Outstation',
                    'car_model'      => 'Toyota Innova Crysta ZX / Fortuner',
                    'daily_price'    => 3800.00,
                    'capacity'       => '7 Seats • Luxury Captain Seats',
                    'tag'            => 'VIP Chauffeur',
                    'driver_name'    => 'Saravanan P',
                    'vehicle_number' => 'TN 07 DZ 9901',
                    'driver_phone'   => '+919840123459',
                    'is_active'      => true,
                    'created_at'     => now(),
                    'updated_at'     => now(),
                ],
            ]);
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('namma_rental_fares');
    }
};
