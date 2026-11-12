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
        // 1. Namma Admins Table
        if (!Schema::hasTable('namma_admins')) {
            Schema::create('namma_admins', function (Blueprint $table) {
                $table->id();
                $table->string('name');
                $table->string('email')->unique();
                $table->string('phone')->nullable();
                $table->string('password');
                $table->string('role')->default('admin'); // super_admin or admin
                $table->string('status')->default('active'); // active or inactive
                $table->text('jwt_token')->nullable();
                $table->dateTime('token_expires_at')->nullable();
                $table->dateTime('last_login_at')->nullable();
                $table->timestamps();
            });
        }

        // 2. Add OTP to namma_rides
        if (Schema::hasTable('namma_rides')) {
            if (!Schema::hasColumn('namma_rides', 'otp')) {
                Schema::table('namma_rides', function (Blueprint $table) {
                    $table->string('otp', 6)->default('4819')->after('driver_phone');
                });
            }
        }

        // 3. Promotions Table
        if (!Schema::hasTable('namma_promotions')) {
            Schema::create('namma_promotions', function (Blueprint $table) {
                $table->id();
                $table->string('promo_code')->unique();
                $table->string('title');
                $table->text('description')->nullable();
                $table->decimal('discount_percent', 5, 2)->default(10.00);
                $table->decimal('max_discount', 8, 2)->default(50.00);
                $table->date('valid_until')->nullable();
                $table->string('applicable_app')->default('user_app'); // user_app, driver_app, both
                $table->boolean('is_active')->default(true);
                $table->timestamps();
            });
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('namma_promotions');
        if (Schema::hasColumn('namma_rides', 'otp')) {
            Schema::table('namma_rides', function (Blueprint $table) {
                $table->dropColumn('otp');
            });
        }
        Schema::dropIfExists('namma_admins');
    }
};
