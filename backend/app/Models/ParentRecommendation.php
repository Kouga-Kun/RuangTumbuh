<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class ParentRecommendation extends Model
{
    use HasFactory;

    protected $fillable = [
        'child_profile_id',
        'source_interest_result_id',
        'source_ability_result_id',
        'grade_band_snapshot',
        'is_initial_exploration',
        'summary',
        'home_activities',
        'learning_tips',
        'suggested_careers',
        'data_sources',
        'generated_at',
    ];

    protected function casts(): array
    {
        return [
            'is_initial_exploration' => 'boolean',
            'home_activities' => 'array',
            'learning_tips' => 'array',
            'suggested_careers' => 'array',
            'data_sources' => 'array',
            'generated_at' => 'datetime',
        ];
    }

    public function child(): BelongsTo
    {
        return $this->belongsTo(ChildProfile::class, 'child_profile_id');
    }

    public function homeActivityItems(): HasMany
    {
        return $this->hasMany(ChildHomeActivityRecommendation::class, 'parent_recommendation_id')
            ->orderBy('rank_order');
    }
}
