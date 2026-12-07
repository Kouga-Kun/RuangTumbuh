<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ParentProfile extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'relationship_type',
        'phone',
        'city',
        'province',
        'parent_pin_hash',
        'notification_preferences',
        'privacy_preferences',
    ];

    protected $hidden = [
        'parent_pin_hash',
    ];

    protected $appends = [
        'has_pin',
    ];

    protected function casts(): array
    {
        return [
            'notification_preferences' => 'array',
            'privacy_preferences' => 'array',
        ];
    }

    public function getHasPinAttribute(): bool
    {
        return ! empty($this->parent_pin_hash);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
