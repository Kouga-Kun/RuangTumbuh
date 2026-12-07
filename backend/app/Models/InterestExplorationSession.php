<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

class InterestExplorationSession extends Model
{
    use HasFactory;

    public const STATUS_IN_PROGRESS = 'in_progress';
    public const STATUS_COMPLETED = 'completed';
    public const STATUS_ABANDONED = 'abandoned';

    protected $fillable = [
        'child_profile_id',
        'grade_level_snapshot',
        'grade_band_snapshot',
        'cycle_number',
        'session_in_cycle',
        'status',
        'questions_snapshot',
        'total_questions',
        'answered_count',
        'valid_answered_count',
        'null_answered_count',
        'current_question_index',
        'idempotency_key',
        'stars_earned',
        'started_at',
        'last_saved_at',
        'completed_at',
    ];

    protected function casts(): array
    {
        return [
            'child_profile_id' => 'integer',
            'grade_level_snapshot' => 'integer',
            'cycle_number' => 'integer',
            'session_in_cycle' => 'integer',
            'questions_snapshot' => 'array',
            'total_questions' => 'integer',
            'answered_count' => 'integer',
            'valid_answered_count' => 'integer',
            'null_answered_count' => 'integer',
            'current_question_index' => 'integer',
            'stars_earned' => 'integer',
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
        return $this->hasMany(InterestExplorationAnswer::class, 'session_id')
            ->orderBy('question_order');
    }

    public function snapshot(): HasOne
    {
        return $this->hasOne(InterestExplorationSnapshot::class, 'session_id');
    }
}
