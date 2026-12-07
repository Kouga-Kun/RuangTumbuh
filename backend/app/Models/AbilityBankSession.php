<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class AbilityBankSession extends Model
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
        'subject_filter',
        'topic_filter',
        'difficulty_filter',
        'subject_distribution',
        'question_count_requested',
        'question_count_actual',
        'allow_repeat',
        'questions_snapshot',
        'current_question_index',
        'idempotency_key',
        'answered_count',
        'correct_count',
        'wrong_count',
        'score_percentage',
        'duration_seconds',
        'stars_earned',
        'subject_breakdown',
        'topic_breakdown',
        'difficulty_breakdown',
        'started_at',
        'last_saved_at',
        'completed_at',
    ];

    /**
     * Snapshot includes answer keys and explanations for immutable server-side
     * grading and post-submit review; never serialize directly to clients!
     */
    protected $hidden = [
        'questions_snapshot',
    ];

    protected function casts(): array
    {
        return [
            'grade_level_snapshot' => 'integer',
            'subject_distribution' => 'array',
            'question_count_requested' => 'integer',
            'question_count_actual' => 'integer',
            'allow_repeat' => 'boolean',
            'questions_snapshot' => 'array',
            'current_question_index' => 'integer',
            'answered_count' => 'integer',
            'correct_count' => 'integer',
            'wrong_count' => 'integer',
            'score_percentage' => 'float',
            'duration_seconds' => 'integer',
            'stars_earned' => 'integer',
            'subject_breakdown' => 'array',
            'topic_breakdown' => 'array',
            'difficulty_breakdown' => 'array',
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
        return $this->hasMany(AbilityBankAnswer::class, 'session_id')
            ->orderBy('question_order');
    }
}
