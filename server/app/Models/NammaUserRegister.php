<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class NammaUserRegister extends Model
{
    protected $table = 'namma_user_registers';

    protected $fillable = [
        'name',
        'phone',
        'email',
        'gender',
        'dob',
    ];
}
