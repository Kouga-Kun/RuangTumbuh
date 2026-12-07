<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class PersonalityQuestion extends Model
{
    use HasFactory, SoftDeletes;

    protected $fillable = [
        'code',
        'dimension_id',
        'grade_band',
        'prompt_text',
        'context_story',
        'illustration_key',
        'audio_transcript',
        'sort_order',
        'is_active',
        'created_by',
    ];

    protected function casts(): array
    {
        return [
            'sort_order' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function dimension(): BelongsTo
    {
        return $this->belongsTo(PersonalityDimension::class, 'dimension_id');
    }

    public function options(): HasMany
    {
        return $this->hasMany(PersonalityQuestionOption::class, 'question_id')->orderBy('sort_order');
    }

    public function answers(): HasMany
    {
        return $this->hasMany(PersonalityAnswer::class, 'question_id');
    }
}
