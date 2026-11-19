<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class NammaUserSavedLocation extends Model
{
    use HasFactory;

    protected $table = 'namma_user_saved_locations';

    protected $fillable = [
        'phone',
        'type',
        'address',
        'latitude',
        'longitude',
    ];

    protected $casts = [
        'latitude' => 'float',
        'longitude' => 'float',
    ];
}
