<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class NammaBanner extends Model
{
    use HasFactory;

    protected $table = 'namma_banners';

    protected $fillable = [
        'name',
        'description',
        'link',
        'image',
        'expired_date',
        'is_active',
    ];

    protected $casts = [
        'is_active' => 'boolean',
        'expired_date' => 'date',
    ];

    protected $appends = [
        'image_url',
    ];

    public function getImageUrlAttribute()
    {
        if (!$this->image) {
            return null;
        }

        $raw = trim($this->image);

        // If it was stored with an old ngrok domain or localhost, extract the path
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
