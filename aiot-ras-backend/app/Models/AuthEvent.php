<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class AuthEvent extends Model
{
    public const UPDATED_AT = null;

    protected $fillable = [
        'user_id',
        'email_hash',
        'method',
        'outcome',
        'ip',
        'user_agent',
        'created_at',
    ];

    public function user()
    {
        return $this->belongsTo(User::class);
    }
}
