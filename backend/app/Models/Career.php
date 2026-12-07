<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class Career extends Model
{
    use HasFactory, SoftDeletes;

    protected $fillable = [
        'slug',
        'title',
        'kid_friendly_title',
        'category',
        'description',
        'kid_friendly_description',
        'kid_fun_facts',
        'kid_daily_activities',
        'illustration_key',
        'audio_url',
        'min_grade_level',
        'is_kid_visible',
        'responsibilities',
        'required_skills',
        'education_requirements',
        'career_path',
        'growth_outlook',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'responsibilities' => 'array',
            'required_skills' => 'array',
            'career_path' => 'array',
            'kid_fun_facts' => 'array',
            'kid_daily_activities' => 'array',
            'min_grade_level' => 'integer',
            'is_kid_visible' => 'boolean',
            'is_active' => 'boolean',
        ];
    }

    public function interestCategories(): BelongsToMany
    {
        return $this->belongsToMany(InterestCategory::class, 'career_interest_category')
            ->withTimestamps();
    }

    public function favoritedByChildren(): BelongsToMany
    {
        return $this->belongsToMany(ChildProfile::class, 'child_favorite_careers')->withTimestamps();
    }
}
