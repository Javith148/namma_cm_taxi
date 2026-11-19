<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasTable('namma_rides')) {
            Schema::table('namma_rides', function (Blueprint $table) {
                if (!Schema::hasColumn('namma_rides', 'vehicle_number')) {
                    $table->string('vehicle_number')->nullable()->after('driver_phone');
                }
                if (!Schema::hasColumn('namma_rides', 'rating')) {
                    $table->tinyInteger('rating')->nullable()->default(5)->after('payment_status');
                }
                if (!Schema::hasColumn('namma_rides', 'compliments')) {
                    $table->text('compliments')->nullable()->after('rating');
                }
            });
        }
    }

    public function down(): void
    {
        if (Schema::hasTable('namma_rides')) {
            Schema::table('namma_rides', function (Blueprint $table) {
                if (Schema::hasColumn('namma_rides', 'vehicle_number')) {
                    $table->dropColumn('vehicle_number');
                }
                if (Schema::hasColumn('namma_rides', 'rating')) {
                    $table->dropColumn('rating');
                }
                if (Schema::hasColumn('namma_rides', 'compliments')) {
                    $table->dropColumn('compliments');
                }
            });
        }
    }
};
