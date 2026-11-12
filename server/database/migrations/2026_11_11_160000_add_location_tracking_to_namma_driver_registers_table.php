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
        Schema::table('namma_driver_registers', function (Blueprint $table) {
            if (!Schema::hasColumn('namma_driver_registers', 'current_lat')) {
                $table->decimal('current_lat', 10, 7)->nullable()->after('wallet_balance');
            }
            if (!Schema::hasColumn('namma_driver_registers', 'current_lng')) {
                $table->decimal('current_lng', 10, 7)->nullable()->after('current_lat');
            }
            if (!Schema::hasColumn('namma_driver_registers', 'heading')) {
                $table->double('heading')->nullable()->default(0)->after('current_lng');
            }
            if (!Schema::hasColumn('namma_driver_registers', 'speed')) {
                $table->double('speed')->nullable()->default(0)->after('heading');
            }
            if (!Schema::hasColumn('namma_driver_registers', 'last_location_updated_at')) {
                $table->timestamp('last_location_updated_at')->nullable()->after('speed');
            }
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('namma_driver_registers', function (Blueprint $table) {
            $table->dropColumn([
                'current_lat',
                'current_lng',
                'heading',
                'speed',
                'last_location_updated_at',
            ]);
        });
    }
};
