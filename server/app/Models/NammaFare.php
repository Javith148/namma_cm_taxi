<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class NammaFare extends Model
{
    use HasFactory;

    protected $table = 'namma_fares';

    protected $fillable = [
        'vehicle_category',
        'base_fare',
        'per_km_rate',
        'min_fare',
        'description',
        'is_active',
    ];
}
