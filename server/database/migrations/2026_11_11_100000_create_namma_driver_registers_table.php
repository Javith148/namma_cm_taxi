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
        Schema::create('namma_driver_registers', function (Blueprint $table) {
            $table->id();
            $table->string('driver_id')->unique()->nullable();
            $table->string('name');
            $table->string('phone')->unique();
            $table->string('email')->nullable();
            $table->string('city')->default('Chennai');
            $table->string('vehicle_category')->default('Daily Ride (Mini Cab)');
            $table->string('vehicle_model')->nullable();
            $table->string('vehicle_number')->nullable();
            $table->string('license_number')->nullable();
            $table->string('account_status')->default('approved'); // Auto-approved for fast onboarding
            $table->text('rejection_reason')->nullable();
            $table->string('profile_photo_path')->nullable();
            $table->string('license_front_path')->nullable();
            $table->string('license_back_path')->nullable();
            $table->string('rc_book_path')->nullable();
            $table->string('bank_name')->nullable();
            $table->string('account_number')->nullable();
            $table->string('ifsc_code')->nullable();
            $table->string('account_holder_name')->nullable();
            $table->decimal('rating', 3, 2)->default(5.00);
            $table->integer('total_trips')->default(0);
            $table->decimal('wallet_balance', 10, 2)->default(0.00);
            $table->boolean('is_online')->default(false);
            $table->timestamps();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('namma_driver_registers');
    }
};
