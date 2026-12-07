<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PersonalityResult extends Model
{
    use HasFactory;

    public const PATTERN_INTROVERT = 'introvert_tendency';
    public const PATTERN_EXTROVERT = 'extrovert_tendency';
    public const PATTERN_AMBIVERT = 'ambivert_mixed';
    public const PATTERN_SITUATIONAL = 'situational_flexible';
    public const PATTERN_INSUFFICIENT = 'insufficient_pattern';

    /**
     * Daftar resmi kode pola hasil. 'omnivert' SENGAJA tidak ada dan tidak boleh menjadi hasil asesmen otomatis.
     */
    public const ALLOWED_PATTERNS = [
        self::PATTERN_INTROVERT,
        self::PATTERN_EXTROVERT,
        self::PATTERN_AMBIVERT,
        self::PATTERN_SITUATIONAL,
        self::PATTERN_INSUFFICIENT,
    ];

    public const STANDARD_DISCLAIMER = 'Hasil ini merupakan gambaran eksploratif berdasarkan jawaban anak pada saat pengerjaan. Kepribadian dan perilaku anak masih berkembang serta dapat berbeda bergantung pada situasi, pengalaman, dan lingkungan. Hasil ini bukan diagnosis maupun tes psikologi profesional.';

    protected $fillable = [
        'session_id',
        'child_profile_id',
        'grade_level_snapshot',
        'grade_band_snapshot',
        'answered_count',
        'expected_count',
        'kid_title',
        'kid_summary',
        'kid_comfort_highlights',
        'kid_new_situation_note',
        'kid_activity_suggestions',
        'parent_general_summary',
        'social_pattern_code',
        'social_pattern_headline',
        'social_pattern_explanation',
        'social_pattern_educational_note',
        'dimensions_summary',
        'comfort_situations',
        'parent_support_recommendations',
        'supportive_context_notes',
        'disclaimer',
        'calculated_at',
    ];

    protected function casts(): array
    {
        return [
            'grade_level_snapshot' => 'integer',
            'answered_count' => 'integer',
            'expected_count' => 'integer',
            'kid_comfort_highlights' => 'array',
            'kid_activity_suggestions' => 'array',
            'dimensions_summary' => 'array',
            'comfort_situations' => 'array',
            'parent_support_recommendations' => 'array',
            'supportive_context_notes' => 'array',
            'calculated_at' => 'datetime',
        ];
    }

    public function session(): BelongsTo
    {
        return $this->belongsTo(PersonalitySession::class, 'session_id');
    }

    public function child(): BelongsTo
    {
        return $this->belongsTo(ChildProfile::class, 'child_profile_id');
    }

    /**
     * Format khusus Child Mode: positif, ramah anak, TANPA istilah psikologi abstrak
     * (tanpa introvert/ekstrovert/ambivert/omnivert), tanpa persen, dan tanpa peringkat.
     */
    public function toKidPayload(): array
    {
        return [
            'id' => $this->id,
            'session_id' => $this->session_id,
            'child_profile_id' => $this->child_profile_id,
            'grade_level_snapshot' => $this->grade_level_snapshot,
            'grade_band_snapshot' => $this->grade_band_snapshot,
            'answered_count' => $this->answered_count,
            'title' => $this->kid_title,
            'summary' => $this->kid_summary,
            'comfort_highlights' => $this->kid_comfort_highlights ?? [],
            'new_situation_note' => $this->kid_new_situation_note,
            'activity_suggestions' => $this->kid_activity_suggestions ?? [],
            'kid_note' => 'Setiap anak itu unik dan hebat! Kebiasaan serta hal yang membuatmu nyaman bisa terus tumbuh dan berubah seiring waktu.',
            'calculated_at' => $this->calculated_at?->toIso8601String(),
        ];
    }

    /**
     * Format lengkap untuk Parent Dashboard (eksploratif, non-diagnostik, tanpa persentase & tanpa label permanen).
     */
    public function toParentPayload(bool $includeAnswers = false): array
    {
        $payload = [
            'id' => $this->id,
            'session_id' => $this->session_id,
            'child_profile_id' => $this->child_profile_id,
            'source_label' => 'Jawaban Anak (Child Mode — Kenali Kepribadianku)',
            'grade_level_snapshot' => $this->grade_level_snapshot,
            'grade_band_snapshot' => $this->grade_band_snapshot,
            'answered_count' => $this->answered_count,
            'expected_count' => $this->expected_count,
            'general_summary' => $this->parent_general_summary,
            'social_interaction_overview' => [
                'pattern_code' => $this->social_pattern_code,
                'headline' => $this->social_pattern_headline,
                'explanation' => $this->social_pattern_explanation,
                'educational_note' => $this->social_pattern_educational_note,
                'is_permanent_label' => false,
                'related_education_slug' => match ($this->social_pattern_code) {
                    self::PATTERN_INTROVERT => 'introvert',
                    self::PATTERN_EXTROVERT => 'ekstrovert',
                    self::PATTERN_AMBIVERT => 'ambivert',
                    default => 'pola-fleksibel-situasional',
                },
            ],
            'dimensions' => $this->dimensions_summary ?? [],
            'comfort_situations' => $this->comfort_situations ?? [],
            'parent_support_recommendations' => $this->parent_support_recommendations ?? [],
            'supportive_context_notes' => $this->supportive_context_notes ?? [],
            'disclaimer' => $this->disclaimer ?: self::STANDARD_DISCLAIMER,
            'calculated_at' => $this->calculated_at?->toIso8601String(),
        ];

        if ($includeAnswers && $this->relationLoaded('session') && $this->session?->relationLoaded('answers')) {
            $payload['answers_snapshot'] = $this->session->answers->map(static fn (PersonalityAnswer $a) => [
                'id' => $a->id,
                'dimension_code' => $a->dimension_code,
                'question_text' => $a->question_text_snapshot,
                'selected_option_text' => $a->option_text_snapshot,
                'tendency_label' => $a->tendency_label_snapshot,
                'behavior_summary' => $a->behavior_summary_snapshot,
            ])->values()->all();
        }

        return $payload;
    }
}
