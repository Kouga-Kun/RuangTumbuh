<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class InterestExplorationSnapshot extends Model
{
    use HasFactory;

    protected $fillable = [
        'child_profile_id',
        'session_id',
        'grade_level_snapshot',
        'grade_band_snapshot',
        'cycle_number',
        'session_in_cycle',
        'sessions_completed_total',
        'questions_answered_cumulative',
        'valid_answers_cumulative',
        'null_answers_cumulative',
        'completeness_percentage',
        'session_domain_breakdown',
        'cumulative_domain_scores',
        'emerging_domains',
        'needs_exploration_domains',
        'kid_summary',
        'parent_summary',
        'calculated_at',
    ];

    protected function casts(): array
    {
        return [
            'child_profile_id' => 'integer',
            'session_id' => 'integer',
            'grade_level_snapshot' => 'integer',
            'cycle_number' => 'integer',
            'session_in_cycle' => 'integer',
            'sessions_completed_total' => 'integer',
            'questions_answered_cumulative' => 'integer',
            'valid_answers_cumulative' => 'integer',
            'null_answers_cumulative' => 'integer',
            'completeness_percentage' => 'float',
            'session_domain_breakdown' => 'array',
            'cumulative_domain_scores' => 'array',
            'emerging_domains' => 'array',
            'needs_exploration_domains' => 'array',
            'calculated_at' => 'datetime',
        ];
    }

    public function child(): BelongsTo
    {
        return $this->belongsTo(ChildProfile::class, 'child_profile_id');
    }

    public function session(): BelongsTo
    {
        return $this->belongsTo(InterestExplorationSession::class, 'session_id');
    }
}
