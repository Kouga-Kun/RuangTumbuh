<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class ChildActivityResult extends Model
{
    use HasFactory;

    protected $fillable = [
        'attempt_id',
        'child_profile_id',
        'activity_id',
        'module_type',
        'activity_version',
        'grade_band_snapshot',
        'stars_earned',
        'overall_score',
        'dominant_categories',
        'kid_feedback',
        'parent_summary',
        'interpretation',
        'calculated_at',
    ];

    protected function casts(): array
    {
        return [
            'activity_version' => 'integer',
            'stars_earned' => 'integer',
            'overall_score' => 'float',
            'dominant_categories' => 'array',
            'interpretation' => 'array',
            'calculated_at' => 'datetime',
        ];
    }

    public function attempt(): BelongsTo
    {
        return $this->belongsTo(ChildActivityAttempt::class, 'attempt_id');
    }

    public function child(): BelongsTo
    {
        return $this->belongsTo(ChildProfile::class, 'child_profile_id');
    }

    public function activity(): BelongsTo
    {
        return $this->belongsTo(SdActivity::class, 'activity_id');
    }

    public function details(): HasMany
    {
        return $this->hasMany(ChildActivityResultDetail::class, 'result_id')->orderBy('rank');
    }
}
