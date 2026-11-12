<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        // 1. Remove duplicate records keeping the first one
        DB::statement('
            DELETE t1 FROM namma_user_registers t1
            INNER JOIN namma_user_registers t2 
            WHERE t1.id > t2.id AND t1.phone = t2.phone
        ');

        // 2. Add Unique constraint
        Schema::table('namma_user_registers', function (Blueprint $table) {
            $table->unique('phone');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('namma_user_registers', function (Blueprint $table) {
            $table->dropUnique(['phone']);
        });
    }
};
