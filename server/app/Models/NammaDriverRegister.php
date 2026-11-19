<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class NammaDriverRegister extends Model
{
    use HasFactory;

    protected $table = 'namma_driver_registers';

    protected $fillable = [
        'driver_id',
        'name',
        'phone',
        'email',
        'city',
        'district',
        'area',
        'vehicle_category',
        'vehicle_model',
        'vehicle_number',
        'license_number',
        'account_status',
        'rejection_reason',
        'profile_photo_path',
        'license_front_path',
        'license_back_path',
        'rc_book_path',
        'bank_name',
        'branch_name',
        'account_number',
        'ifsc_code',
        'account_holder_name',
        'payment_method',
        'payment_status',
        'payment_amount',
        'payment_txn_id',
        'rating',
        'total_trips',
        'wallet_balance',
        'is_online',
        'current_lat',
        'current_lng',
        'heading',
        'speed',
        'last_location_updated_at',
    ];

    protected $casts = [
        'is_online'                => 'boolean',
        'current_lat'              => 'float',
        'current_lng'              => 'float',
        'heading'                  => 'float',
        'speed'                    => 'float',
        'rating'                   => 'float',
        'total_trips'              => 'integer',
        'wallet_balance'           => 'float',
        'payment_amount'           => 'float',
        'last_location_updated_at' => 'datetime',
    ];

    /**
     * Map vehicle_category to standardized icon slug
     * auto, bike, mini, sedan, suv
     */
    public function getVehicleTypeSlugAttribute(): string
    {
        $cat = strtolower($this->vehicle_category ?? '');
        if (str_contains($cat, 'auto') || str_contains($cat, 'rickshaw')) {
            return 'auto';
        }
        if (str_contains($cat, 'bike') || str_contains($cat, 'moto') || str_contains($cat, 'two')) {
            return 'bike';
        }
        if (str_contains($cat, 'suv') || str_contains($cat, 'xl') || str_contains($cat, 'innova')) {
            return 'suv';
        }
        if (str_contains($cat, 'sedan') || str_contains($cat, 'prime') || str_contains($cat, 'dzire')) {
            return 'sedan';
        }
        return 'mini';
    }

    public function getProfilePhotoPathAttribute($value)
    {
        return $this->cleanMediaUrl($value);
    }

    public function getLicenseFrontPathAttribute($value)
    {
        return $this->cleanMediaUrl($value);
    }

    public function getLicenseBackPathAttribute($value)
    {
        return $this->cleanMediaUrl($value);
    }

    public function getRcBookPathAttribute($value)
    {
        return $this->cleanMediaUrl($value);
    }

    private function cleanMediaUrl($value)
    {
        if (empty($value)) return $value;
        $raw = trim($value);
        if (str_starts_with($raw, 'http://') || str_starts_with($raw, 'https://')) {
            $parsed = parse_url($raw);
            $path = $parsed['path'] ?? '';
            if (!empty($path) && isset($parsed['host']) && (str_contains($parsed['host'], 'ngrok') || $parsed['host'] === 'localhost' || $parsed['host'] === '127.0.0.1')) {
                return url('/' . ltrim($path, '/'));
            }
            return $raw;
        }
        return url('/' . ltrim($raw, '/'));
    }
}
