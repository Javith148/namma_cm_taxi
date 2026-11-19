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
        if (Schema::hasTable('namma_admins') && !Schema::hasColumn('namma_admins', 'permissions')) {
            Schema::table('namma_admins', function (Blueprint $table) {
                $table->text('permissions')->nullable()->after('role');
            });
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        if (Schema::hasTable('namma_admins') && Schema::hasColumn('namma_admins', 'permissions')) {
            Schema::table('namma_admins', function (Blueprint $table) {
                $table->dropColumn('permissions');
            });
        }
    }
};
