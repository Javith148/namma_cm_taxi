<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class NammaRide extends Model
{
    use HasFactory;

    protected $table = 'namma_rides';

    protected $fillable = [
        'booking_id',
        'user_name',
        'user_phone',
        'driver_id',
        'driver_name',
        'driver_phone',
        'otp',
        'pickup_address',
        'drop_address',
        'vehicle_category',
        'fare_amount',
        'distance_km',
        'payment_method',
        'payment_status',
        'status',
    ];
}
