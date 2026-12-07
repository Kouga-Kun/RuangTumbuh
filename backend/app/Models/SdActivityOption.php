<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class SdActivityOption extends Model
{
    use HasFactory;

    protected $fillable = [
        'question_id',
        'option_label',
        'option_text',
        'illustration_key',
        'media_image_url',
        'media_audio_url',
        'score_value',
        'is_correct',
        'mapped_interest_category_id',
        'sort_order',
    ];

    protected $hidden = [
        'score_value',
        'is_correct',
        'mapped_interest_category_id',
    ];

    protected function casts(): array
    {
        return [
            'score_value' => 'integer',
            'is_correct' => 'boolean',
            'sort_order' => 'integer',
        ];
    }

    public function question(): BelongsTo
    {
        return $this->belongsTo(SdActivityQuestion::class, 'question_id');
    }

    public function mappedInterestCategory(): BelongsTo
    {
        return $this->belongsTo(InterestCategory::class, 'mapped_interest_category_id');
    }
}
