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
                if (!Schema::hasColumn('namma_broadcast_notifications', 'expires_at')) {
                    $table->timestamp('expires_at')->nullable()->after('is_active');
                }
            });
        }
    }

    public function down(): void
    {
        if (Schema::hasTable('namma_broadcast_notifications')) {
            Schema::table('namma_broadcast_notifications', function (Blueprint $table) {
                if (Schema::hasColumn('namma_broadcast_notifications', 'expires_at')) {
                    $table->dropColumn('expires_at');
                }
            });
        }
    }
};
