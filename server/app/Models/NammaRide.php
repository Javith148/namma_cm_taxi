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
        'vehicle_number',
        'offered_driver_id',
        'rejected_driver_ids',
        'otp',
        'pickup_address',
        'pickup_lat',
        'pickup_lng',
        'drop_address',
        'drop_lat',
        'drop_lng',
        'vehicle_category',
        'vehicle_type_slug',
        'fare_amount',
        'distance_km',
        'payment_method',
        'payment_status',
        'rating',
        'compliments',
        'status',
        'accepted_at',
        'arrived_at',
        'started_at',
        'completed_at',
    ];

    protected $casts = [
        'pickup_lat'   => 'float',
        'pickup_lng'   => 'float',
        'drop_lat'     => 'float',
        'drop_lng'     => 'float',
        'fare_amount'  => 'float',
        'distance_km'  => 'float',
        'accepted_at'  => 'datetime',
        'arrived_at'   => 'datetime',
        'started_at'   => 'datetime',
        'completed_at' => 'datetime',
    ];
}
