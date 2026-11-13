<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class NammaBroadcastNotification extends Model
{
    use HasFactory;

    protected $table = 'namma_broadcast_notifications';

    protected $fillable = [
        'target_app',
        'title',
        'message',
        'recipients_count',
    ];
}
