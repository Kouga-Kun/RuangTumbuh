<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class AbilityBankAnswer extends Model
{
    use HasFactory;

    protected $fillable = [
        'session_id',
        'child_profile_id',
        'question_id',
        'question_order',
        'subject',
        'topic',
        'difficulty',
        'selected_option',
        'correct_option_snapshot',
        'is_correct',
        'question_text_snapshot',
        'options_snapshot',
        'selected_option_text_snapshot',
        'correct_option_text_snapshot',
        'explanation_snapshot',
    ];

    /**
     * Keep answer keys, correctness, and explanations hidden by default.
     * Only completed session review endpoints explicitly emit these fields.
     */
    protected $hidden = [
        'correct_option_snapshot',
        'correct_option_text_snapshot',
        'explanation_snapshot',
        'is_correct',
    ];

    protected function casts(): array
    {
        return [
            'question_id' => 'integer',
            'question_order' => 'integer',
            'is_correct' => 'boolean',
            'options_snapshot' => 'array',
        ];
    }

    public function session(): BelongsTo
    {
        return $this->belongsTo(AbilityBankSession::class, 'session_id');
    }

    public function child(): BelongsTo
    {
        return $this->belongsTo(ChildProfile::class, 'child_profile_id');
    }

    public function question(): BelongsTo
    {
        return $this->belongsTo(AbilityBankQuestion::class, 'question_id');
    }
}
