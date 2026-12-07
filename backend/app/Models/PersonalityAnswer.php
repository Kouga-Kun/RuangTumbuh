<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PersonalityAnswer extends Model
{
    use HasFactory;

    protected $fillable = [
        'session_id',
        'question_id',
        'option_id',
        'dimension_code',
        'tendency_code_snapshot',
        'tendency_label_snapshot',
        'social_signal_snapshot',
        'question_text_snapshot',
        'option_text_snapshot',
        'behavior_summary_snapshot',
    ];

    public function session(): BelongsTo
    {
        return $this->belongsTo(PersonalitySession::class, 'session_id');
    }

    public function question(): BelongsTo
    {
        return $this->belongsTo(PersonalityQuestion::class, 'question_id')->withTrashed();
    }

    public function option(): BelongsTo
    {
        return $this->belongsTo(PersonalityQuestionOption::class, 'option_id')->withTrashed();
    }
}
