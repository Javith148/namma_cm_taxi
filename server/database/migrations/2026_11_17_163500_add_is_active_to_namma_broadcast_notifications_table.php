<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasTable('namma_broadcast_notifications')) {
            Schema::table('namma_broadcast_notifications', function (Blueprint $table) {
                if (!Schema::hasColumn('namma_broadcast_notifications', 'is_active')) {
                    $table->boolean('is_active')->default(true)->after('recipients_count');
                }
            });
        }
    }

    public function down(): void
    {
        if (Schema::hasTable('namma_broadcast_notifications')) {
            Schema::table('namma_broadcast_notifications', function (Blueprint $table) {
                if (Schema::hasColumn('namma_broadcast_notifications', 'is_active')) {
                    $table->dropColumn('is_active');
                }
            });
        }
    }
};
