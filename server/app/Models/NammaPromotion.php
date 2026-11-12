<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class NammaPromotion extends Model
{
    use HasFactory;

    protected $table = 'namma_promotions';

    protected $fillable = [
        'promo_code',
        'title',
        'description',
        'discount_percent',
        'max_discount',
        'valid_until',
        'applicable_app',
        'is_active',
    ];
}
