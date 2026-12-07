<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

class PersonalitySession extends Model
{
    use HasFactory;

    public const STATUS_IN_PROGRESS = 'in_progress';
    public const STATUS_COMPLETED = 'completed';
    public const STATUS_ABANDONED = 'abandoned';

    protected $fillable = [
        'child_profile_id',
        'grade_level_snapshot',
        'grade_band_snapshot',
        'status',
        'question_ids_snapshot',
        'current_question_index',
        'idempotency_key',
        'started_at',
        'last_saved_at',
        'completed_at',
    ];

    protected function casts(): array
    {
        return [
            'grade_level_snapshot' => 'integer',
            'question_ids_snapshot' => 'array',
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

    public function answers(): HasMany
    {
        return $this->hasMany(PersonalityAnswer::class, 'session_id');
    }

    public function result(): HasOne
    {
        return $this->hasOne(PersonalityResult::class, 'session_id');
    }
}
