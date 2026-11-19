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
        // 1. Promo Banners uploaded by Admin
        if (!Schema::hasTable('namma_banners')) {
            Schema::create('namma_banners', function (Blueprint $table) {
                $table->id();
                $table->string('name');
                $table->text('description')->nullable();
                $table->string('link', 500)->nullable();
                $table->string('image');
                $table->date('expired_date')->nullable();
                $table->boolean('is_active')->default(true);
                $table->timestamps();
            });
        }

        // 2. User Saved Locations (Home, Work, etc.)
        if (!Schema::hasTable('namma_user_saved_locations')) {
            Schema::create('namma_user_saved_locations', function (Blueprint $table) {
                $table->id();
                $table->string('phone');
                $table->string('type'); // 'home' or 'work'
                $table->text('address');
                $table->decimal('latitude', 10, 7)->nullable();
                $table->decimal('longitude', 10, 7)->nullable();
                $table->timestamps();

                $table->unique(['phone', 'type']);
            });
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('namma_user_saved_locations');
        Schema::dropIfExists('namma_banners');
    }
};
