<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ChildProgressReport extends Model
{
    use HasFactory;

    protected $fillable = [
        'child_profile_id',
        'period_label',
        'period_start',
        'period_end',
        'grade_level_snapshot',
        'activities_completed',
        'stars_earned',
        'interest_snapshot',
        'ability_snapshot',
        'growth_notes',
        'parent_action_items',
        'generated_at',
    ];

    protected function casts(): array
    {
        return [
            'period_start' => 'date:Y-m-d',
            'period_end' => 'date:Y-m-d',
            'grade_level_snapshot' => 'integer',
            'activities_completed' => 'integer',
            'stars_earned' => 'integer',
            'interest_snapshot' => 'array',
            'ability_snapshot' => 'array',
            'parent_action_items' => 'array',
            'generated_at' => 'datetime',
        ];
    }

    public function child(): BelongsTo
    {
        return $this->belongsTo(ChildProfile::class, 'child_profile_id');
    }
}
