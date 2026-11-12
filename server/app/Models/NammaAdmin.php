<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class NammaAdmin extends Model
{
    use HasFactory;

    protected $table = 'namma_admins';

    protected $fillable = [
        'name',
        'email',
        'phone',
        'password',
        'role',
        'status',
        'jwt_token',
        'token_expires_at',
        'last_login_at',
    ];

    protected $hidden = [
        'password',
    ];
}
