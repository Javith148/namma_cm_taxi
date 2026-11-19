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
        if (Schema::hasTable('namma_banners')) {
            Schema::table('namma_banners', function (Blueprint $table) {
                if (!Schema::hasColumn('namma_banners', 'link')) {
                    $table->string('link', 500)->nullable()->after('description');
                }
            });
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        if (Schema::hasTable('namma_banners')) {
            Schema::table('namma_banners', function (Blueprint $table) {
                if (Schema::hasColumn('namma_banners', 'link')) {
                    $table->dropColumn('link');
                }
            });
        }
    }
};
