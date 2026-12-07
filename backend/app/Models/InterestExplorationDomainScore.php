<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class InterestExplorationDomainScore extends Model
{
    use HasFactory;

    protected $fillable = [
        'child_profile_id',
        'domain_id',
        'domain_code',
        'grade_band',
        'snapshot_id',
        'interest_score',
        'raw_score_sum',
        'valid_answers_count',
        'null_answers_count',
        'total_answers_count',
        'completeness_percentage',
        'sufficiency_level',
        'interpretation_code',
        'interpretation_label',
        'interpretation_description',
        'can_show_tendency',
        'calculated_at',
    ];

    protected function casts(): array
    {
        return [
            'child_profile_id' => 'integer',
            'domain_id' => 'integer',
            'snapshot_id' => 'integer',
            'raw_score_sum' => 'integer',
            'valid_answers_count' => 'integer',
            'null_answers_count' => 'integer',
            'total_answers_count' => 'integer',
            'completeness_percentage' => 'float',
            'can_show_tendency' => 'boolean',
            'calculated_at' => 'datetime',
        ];
    }

    public function getNullableScoreAttribute(): ?float
    {
        if ($this->attributes['interest_score'] === null) {
            return null;
        }

        return round((float) $this->attributes['interest_score'], 2);
    }

    public function child(): BelongsTo
    {
        return $this->belongsTo(ChildProfile::class, 'child_profile_id');
    }

    public function domain(): BelongsTo
    {
        return $this->belongsTo(InterestExplorationDomain::class, 'domain_id');
    }

    public function snapshot(): BelongsTo
    {
        return $this->belongsTo(InterestExplorationSnapshot::class, 'snapshot_id');
    }
}
