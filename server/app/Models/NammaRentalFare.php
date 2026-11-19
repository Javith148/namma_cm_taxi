<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class NammaRentalFare extends Model
{
    use HasFactory;

    protected $table = 'namma_rental_fares';

    protected $fillable = [
        'car_id',
        'name',
        'name_ta',
        'category',
        'car_model',
        'daily_price',
        'capacity',
        'tag',
        'driver_name',
        'vehicle_number',
        'driver_phone',
        'is_active',
    ];

    protected $casts = [
        'daily_price' => 'float',
        'is_active'   => 'boolean',
    ];
}
