<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ChildActivityAnswer extends Model
{
    use HasFactory;

    protected $fillable = [
        'attempt_id',
        'question_id',
        'option_id',
        'response_payload',
        'is_correct',
        'earned_score',
    ];

    protected function casts(): array
    {
        return [
            'response_payload' => 'array',
            'is_correct' => 'boolean',
            'earned_score' => 'float',
        ];
    }

    public function attempt(): BelongsTo
    {
        return $this->belongsTo(ChildActivityAttempt::class, 'attempt_id');
    }

    public function question(): BelongsTo
    {
        return $this->belongsTo(SdActivityQuestion::class, 'question_id');
    }

    public function option(): BelongsTo
    {
        return $this->belongsTo(SdActivityOption::class, 'option_id');
    }
}
