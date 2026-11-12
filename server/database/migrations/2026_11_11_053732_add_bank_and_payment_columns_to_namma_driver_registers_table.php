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
            if (!Schema::hasColumn('namma_driver_registers', 'branch_name')) {
                $table->string('branch_name')->nullable()->after('bank_name');
            }
            if (!Schema::hasColumn('namma_driver_registers', 'payment_method')) {
                $table->string('payment_method')->nullable()->after('account_holder_name');
            }
            if (!Schema::hasColumn('namma_driver_registers', 'payment_status')) {
                $table->string('payment_status')->nullable()->after('payment_method');
            }
            if (!Schema::hasColumn('namma_driver_registers', 'payment_amount')) {
                $table->decimal('payment_amount', 8, 2)->default(10.00)->after('payment_status');
            }
            if (!Schema::hasColumn('namma_driver_registers', 'payment_txn_id')) {
                $table->string('payment_txn_id')->nullable()->after('payment_amount');
            }
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('namma_driver_registers', function (Blueprint $table) {
            $table->dropColumn(['branch_name', 'payment_method', 'payment_status', 'payment_amount', 'payment_txn_id']);
        });
    }
};
