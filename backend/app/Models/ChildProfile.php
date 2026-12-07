<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class ChildProfile extends Model
{
    use HasFactory, SoftDeletes;

    public const BAND_1_2 = '1-2';
    public const BAND_3_4 = '3-4';
    public const BAND_5_6 = '5-6';

    protected $fillable = [
        'parent_user_id',
        'nickname',
        'full_name',
        'birth_date',
        'grade_level',
        'grade_band',
        'school_name',
        'avatar_code',
        'theme_color',
        'audio_enabled',
        'total_stars',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'birth_date' => 'date:Y-m-d',
            'grade_level' => 'integer',
            'audio_enabled' => 'boolean',
            'total_stars' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public static function resolveGradeBand(int $gradeLevel): string
    {
        if ($gradeLevel <= 2) {
            return self::BAND_1_2;
        }
        if ($gradeLevel <= 4) {
            return self::BAND_3_4;
        }

        return self::BAND_5_6;
    }

    public function parent(): BelongsTo
    {
        return $this->belongsTo(User::class, 'parent_user_id');
    }

    public function consents(): HasMany
    {
        return $this->hasMany(ParentalConsent::class, 'child_profile_id');
    }

    public function activityAttempts(): HasMany
    {
        return $this->hasMany(ChildActivityAttempt::class, 'child_profile_id');
    }

    public function activityResults(): HasMany
    {
        return $this->hasMany(ChildActivityResult::class, 'child_profile_id');
    }

    public function achievements(): BelongsToMany
    {
        return $this->belongsToMany(Achievement::class, 'child_achievements')
            ->withPivot('unlocked_at')
            ->withTimestamps();
    }

    public function favoriteCareers(): BelongsToMany
    {
        return $this->belongsToMany(Career::class, 'child_favorite_careers')
            ->withTimestamps();
    }

    public function careerExplorations(): HasMany
    {
        return $this->hasMany(ChildCareerExploration::class, 'child_profile_id');
    }

    public function activityLogs(): HasMany
    {
        return $this->hasMany(ChildActivityLog::class, 'child_profile_id');
    }

    public function parentRecommendations(): HasMany
    {
        return $this->hasMany(ParentRecommendation::class, 'child_profile_id');
    }

    public function homeActivityRecommendations(): HasMany
    {
        return $this->hasMany(ChildHomeActivityRecommendation::class, 'child_profile_id');
    }

    public function progressReports(): HasMany
    {
        return $this->hasMany(ChildProgressReport::class, 'child_profile_id');
    }

    public function personalitySessions(): HasMany
    {
        return $this->hasMany(PersonalitySession::class, 'child_profile_id');
    }

    public function personalityResults(): HasMany
    {
        return $this->hasMany(PersonalityResult::class, 'child_profile_id');
    }

    public function personalityObservations(): HasMany
    {
        return $this->hasMany(ParentPersonalityObservation::class, 'child_profile_id');
    }

    public function abilityBankSessions(): HasMany
    {
        return $this->hasMany(AbilityBankSession::class, 'child_profile_id');
    }

    public function abilityBankAnswers(): HasMany
    {
        return $this->hasMany(AbilityBankAnswer::class, 'child_profile_id');
    }

    public function interestExplorationSessions(): HasMany
    {
        return $this->hasMany(InterestExplorationSession::class, 'child_profile_id');
    }

    public function interestExplorationSnapshots(): HasMany
    {
        return $this->hasMany(InterestExplorationSnapshot::class, 'child_profile_id');
    }

    public function interestExplorationDomainScores(): HasMany
    {
        return $this->hasMany(InterestExplorationDomainScore::class, 'child_profile_id');
    }
}
