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
        'permissions',
        'status',
        'jwt_token',
        'token_expires_at',
        'last_login_at',
    ];

    protected $casts = [
        'permissions' => 'array',
    ];

    protected $hidden = [
        'password',
    ];

    /**
     * Check if this admin is Super Admin
     */
    public function isSuperAdmin(): bool
    {
        return $this->role === 'super_admin';
    }

    /**
     * Check if admin has Action permission (Add, Edit, Delete) for given module.
     * Super Admin has full write permission everywhere.
     * Operations Admin can only Action if module is in their permissions array.
     */
    public function canAction(string $module): bool
    {
        if ($this->isSuperAdmin()) {
            return true;
        }

        $perms = $this->permissions;
        if (!is_array($perms)) {
            $perms = json_decode($perms ?? '[]', true) ?: [];
        }

        return in_array($module, $perms);
    }
}
