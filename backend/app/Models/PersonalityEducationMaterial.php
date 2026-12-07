<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

class PersonalityEducationMaterial extends Model
{
    use HasFactory, SoftDeletes;

    public const VALID_SECTION_TYPES = [
        'intro',
        'spectrum_term',
        'myth_vs_fact',
        'mixed_tendency',
        'parenting_guide',
        'practical_tips',
    ];

    public const VALID_TERM_KEYS = [
        'introvert',
        'ekstrovert',
        'ambivert',
        'omnivert',
        'situational',
    ];

    protected $fillable = [
        'slug',
        'section_type',
        'term_key',
        'title',
        'subtitle',
        'summary',
        'is_popular_term_only',
        'popular_term_notice',
        'body_paragraphs',
        'characteristics',
        'child_behavior_examples',
        'common_misunderstandings',
        'positive_potentials',
        'comfort_needs',
        'parent_guidance',
        'suggested_activities',
        'comparison_overview',
        'comparison_key_note',
        'sort_order',
        'is_active',
        'created_by',
    ];

    protected function casts(): array
    {
        return [
            'is_popular_term_only' => 'boolean',
            'body_paragraphs' => 'array',
            'characteristics' => 'array',
            'child_behavior_examples' => 'array',
            'common_misunderstandings' => 'array',
            'positive_potentials' => 'array',
            'comfort_needs' => 'array',
            'parent_guidance' => 'array',
            'suggested_activities' => 'array',
            'sort_order' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }
}
