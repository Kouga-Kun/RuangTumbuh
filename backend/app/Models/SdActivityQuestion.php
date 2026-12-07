<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class SdActivityQuestion extends Model
{
    use HasFactory, SoftDeletes;

    protected $fillable = [
        'activity_id',
        'interest_category_id',
        'skill_domain',
        'prompt_text',
        'question_format',
        'difficulty_level',
        'illustration_key',
        'media_image_url',
        'media_audio_url',
        'audio_transcript',
        'hint_text',
        'weight',
        'sort_order',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'weight' => 'float',
            'sort_order' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function activity(): BelongsTo
    {
        return $this->belongsTo(SdActivity::class, 'activity_id');
    }

    public function interestCategory(): BelongsTo
    {
        return $this->belongsTo(InterestCategory::class, 'interest_category_id');
    }

    public function options(): HasMany
    {
        return $this->hasMany(SdActivityOption::class, 'question_id')->orderBy('sort_order');
    }
}
