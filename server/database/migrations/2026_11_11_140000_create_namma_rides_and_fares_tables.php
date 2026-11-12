<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        if (!Schema::hasTable('namma_fares')) {
            Schema::create('namma_fares', function (Blueprint $table) {
                $table->id();
                $table->string('vehicle_category')->unique();
                $table->decimal('base_fare', 8, 2)->default(40.00);
                $table->decimal('per_km_rate', 8, 2)->default(15.00);
                $table->decimal('min_fare', 8, 2)->default(40.00);
                $table->string('description')->nullable();
                $table->boolean('is_active')->default(true);
                $table->timestamps();
            });
        }

        if (!Schema::hasTable('namma_rides')) {
            Schema::create('namma_rides', function (Blueprint $table) {
                $table->id();
                $table->string('booking_id')->unique();
                $table->string('user_name');
                $table->string('user_phone');
                $table->string('driver_id')->nullable();
                $table->string('driver_name')->nullable();
                $table->string('driver_phone')->nullable();
                $table->string('pickup_address');
                $table->string('drop_address');
                $table->string('vehicle_category');
                $table->decimal('fare_amount', 8, 2);
                $table->decimal('distance_km', 5, 2)->default(5.0);
                $table->string('payment_method')->default('upi');
                $table->string('payment_status')->default('completed');
                $table->string('status')->default('completed'); // requested, accepted, in_progress, completed, cancelled
                $table->timestamps();
            });
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('namma_rides');
        Schema::dropIfExists('namma_fares');
    }
};
