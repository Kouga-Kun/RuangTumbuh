<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class SdActivity extends Model
{
    use HasFactory, SoftDeletes;

    public const MODULE_INTEREST = 'interest_exploration';
    public const MODULE_ABILITY = 'ability_challenge';

    protected $fillable = [
        'code',
        'version',
        'module_type',
        'grade_band',
        'title',
        'kid_title',
        'description',
        'instructions',
        'audio_intro_text',
        'audio_intro_url',
        'illustration_key',
        'estimated_minutes',
        'reward_stars',
        'is_active',
        'archived_at',
        'created_by',
    ];

    protected function casts(): array
    {
        return [
            'version' => 'integer',
            'estimated_minutes' => 'integer',
            'reward_stars' => 'integer',
            'is_active' => 'boolean',
            'archived_at' => 'datetime',
        ];
    }

    public function scopeActive(Builder $query): Builder
    {
        return $query->where('is_active', true)->whereNull('archived_at');
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public function questions(): HasMany
    {
        return $this->hasMany(SdActivityQuestion::class, 'activity_id')->orderBy('sort_order');
    }

    public function attempts(): HasMany
    {
        return $this->hasMany(ChildActivityAttempt::class, 'activity_id');
    }

    public function results(): HasMany
    {
        return $this->hasMany(ChildActivityResult::class, 'activity_id');
    }
}
