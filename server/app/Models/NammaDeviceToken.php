<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class NammaDeviceToken extends Model
{
    use HasFactory;

    protected $table = 'namma_device_tokens';

    protected $fillable = [
        'fcm_token',
        'app_type',
        'phone',
        'platform',
        'last_active_at',
    ];

    protected $casts = [
        'last_active_at' => 'datetime',
    ];
}
