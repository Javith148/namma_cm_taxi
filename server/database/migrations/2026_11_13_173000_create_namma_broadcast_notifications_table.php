<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (!Schema::hasTable('namma_broadcast_notifications')) {
            Schema::create('namma_broadcast_notifications', function (Blueprint $table) {
                $table->id();
                $table->string('target_app')->default('both'); // 'both', 'user', 'driver'
                $table->string('title');
                $table->text('message');
                $table->integer('recipients_count')->default(0);
                $table->timestamps();
            });
        }

        if (!Schema::hasTable('namma_device_tokens')) {
            Schema::create('namma_device_tokens', function (Blueprint $table) {
                $table->id();
                $table->string('fcm_token', 500)->unique();
                $table->string('app_type')->default('user'); // 'user', 'driver'
                $table->string('phone')->nullable();
                $table->string('platform')->default('android');
                $table->timestamp('last_active_at')->nullable();
                $table->timestamps();
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('namma_device_tokens');
        Schema::dropIfExists('namma_broadcast_notifications');
    }
};
