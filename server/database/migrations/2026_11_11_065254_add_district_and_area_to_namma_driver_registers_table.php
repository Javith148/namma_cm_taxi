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
            if (!Schema::hasColumn('namma_driver_registers', 'district')) {
                $table->string('district')->default('Coimbatore')->nullable()->after('city');
            }
            if (!Schema::hasColumn('namma_driver_registers', 'area')) {
                $table->string('area')->nullable()->after('district');
            }
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('namma_driver_registers', function (Blueprint $table) {
            $table->dropColumn(['district', 'area']);
        });
    }
};
