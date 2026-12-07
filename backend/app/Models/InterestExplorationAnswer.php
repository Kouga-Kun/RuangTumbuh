<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class InterestExplorationAnswer extends Model
{
    use HasFactory;

    protected $fillable = [
        'session_id',
        'child_profile_id',
        'question_id',
        'domain_id',
        'domain_code',
        'question_order',
        'question_code_snapshot',
        'question_text_snapshot',
        'response_code',
        'response_label_snapshot',
        'response_score',
        'answered_at',
    ];

    protected $hidden = [
        'response_score',
    ];

    protected function casts(): array
    {
        return [
            'session_id' => 'integer',
            'child_profile_id' => 'integer',
            'question_id' => 'integer',
            'domain_id' => 'integer',
            'question_order' => 'integer',
            // Explicitly preserve NULL (never cast NULL to 0!)
            'answered_at' => 'datetime',
        ];
    }

    public function getNumericScoreAttribute(): ?int
    {
        if ($this->attributes['response_score'] === null) {
            return null;
        }

        return (int) $this->attributes['response_score'];
    }

    public function session(): BelongsTo
    {
        return $this->belongsTo(InterestExplorationSession::class, 'session_id');
    }

    public function child(): BelongsTo
    {
        return $this->belongsTo(ChildProfile::class, 'child_profile_id');
    }

    public function question(): BelongsTo
    {
        return $this->belongsTo(InterestExplorationQuestion::class, 'question_id');
    }

    public function domain(): BelongsTo
    {
        return $this->belongsTo(InterestExplorationDomain::class, 'domain_id');
    }
}
