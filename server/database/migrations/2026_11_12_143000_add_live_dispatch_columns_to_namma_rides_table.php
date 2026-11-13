<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('namma_rides', function (Blueprint $table) {
            if (!Schema::hasColumn('namma_rides', 'pickup_lat')) {
                $table->decimal('pickup_lat', 10, 7)->nullable()->after('pickup_address');
            }
            if (!Schema::hasColumn('namma_rides', 'pickup_lng')) {
                $table->decimal('pickup_lng', 10, 7)->nullable()->after('pickup_lat');
            }
            if (!Schema::hasColumn('namma_rides', 'drop_lat')) {
                $table->decimal('drop_lat', 10, 7)->nullable()->after('drop_address');
            }
            if (!Schema::hasColumn('namma_rides', 'drop_lng')) {
                $table->decimal('drop_lng', 10, 7)->nullable()->after('drop_lat');
            }
            if (!Schema::hasColumn('namma_rides', 'vehicle_type_slug')) {
                $table->string('vehicle_type_slug')->nullable()->after('vehicle_category');
            }
            if (!Schema::hasColumn('namma_rides', 'offered_driver_id')) {
                $table->string('offered_driver_id')->nullable()->after('driver_phone');
            }
            if (!Schema::hasColumn('namma_rides', 'rejected_driver_ids')) {
                $table->text('rejected_driver_ids')->nullable()->after('offered_driver_id');
            }
            if (!Schema::hasColumn('namma_rides', 'accepted_at')) {
                $table->timestamp('accepted_at')->nullable()->after('status');
            }
            if (!Schema::hasColumn('namma_rides', 'arrived_at')) {
                $table->timestamp('arrived_at')->nullable()->after('accepted_at');
            }
            if (!Schema::hasColumn('namma_rides', 'started_at')) {
                $table->timestamp('started_at')->nullable()->after('arrived_at');
            }
            if (!Schema::hasColumn('namma_rides', 'completed_at')) {
                $table->timestamp('completed_at')->nullable()->after('started_at');
            }
        });
    }

    public function down(): void
    {
        Schema::table('namma_rides', function (Blueprint $table) {
            $table->dropColumn([
                'pickup_lat',
                'pickup_lng',
                'drop_lat',
                'drop_lng',
                'vehicle_type_slug',
                'offered_driver_id',
                'rejected_driver_ids',
                'accepted_at',
                'arrived_at',
                'started_at',
                'completed_at',
            ]);
        });
    }
};
