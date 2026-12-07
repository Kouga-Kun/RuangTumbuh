<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

class ChildActivityAttempt extends Model
{
    use HasFactory;

    public const STATUS_IN_PROGRESS = 'in_progress';
    public const STATUS_COMPLETED = 'completed';
    public const STATUS_ABANDONED = 'abandoned';

    protected $fillable = [
        'child_profile_id',
        'activity_id',
        'module_type',
        'activity_version',
        'grade_band_snapshot',
        'status',
        'current_question_index',
        'idempotency_key',
        'started_at',
        'last_saved_at',
        'completed_at',
    ];

    protected function casts(): array
    {
        return [
            'activity_version' => 'integer',
            'current_question_index' => 'integer',
            'started_at' => 'datetime',
            'last_saved_at' => 'datetime',
            'completed_at' => 'datetime',
        ];
    }

    public function child(): BelongsTo
    {
        return $this->belongsTo(ChildProfile::class, 'child_profile_id');
    }

    public function activity(): BelongsTo
    {
        return $this->belongsTo(SdActivity::class, 'activity_id');
    }

    public function answers(): HasMany
    {
        return $this->hasMany(ChildActivityAnswer::class, 'attempt_id');
    }

    public function result(): HasOne
    {
        return $this->hasOne(ChildActivityResult::class, 'attempt_id');
    }
}
