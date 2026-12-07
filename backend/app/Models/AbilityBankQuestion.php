<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

class AbilityBankQuestion extends Model
{
    use HasFactory, SoftDeletes;

    public const DEFAULT_SOURCE_CODE = 'MAJORFIT_INTERNAL_600_V1';

    public const STATUS_DRAFT = 'draft';
    public const STATUS_NEEDS_REVISION = 'needs_revision';
    public const STATUS_ACTIVE = 'active';
    public const STATUS_ARCHIVED = 'archived';

    public const ALLOWED_STATUSES = [
        self::STATUS_DRAFT,
        self::STATUS_NEEDS_REVISION,
        self::STATUS_ACTIVE,
        self::STATUS_ARCHIVED,
    ];

    public const DIFFICULTY_EASY = 'Mudah';
    public const DIFFICULTY_MEDIUM = 'Menengah';
    public const DIFFICULTY_CHALLENGING = 'Menantang';

    public const ALLOWED_DIFFICULTIES = [
        self::DIFFICULTY_EASY,
        self::DIFFICULTY_MEDIUM,
        self::DIFFICULTY_CHALLENGING,
    ];

    public const ALLOWED_OPTIONS = ['A', 'B', 'C', 'D'];

    public const SUBJECT_QUOTAS_PER_GRADE = [
        'Matematika' => 20,
        'Bahasa Indonesia' => 20,
        'IPAS' => 15,
        'Bahasa Inggris' => 15,
        'Pendidikan Pancasila' => 15,
        'Penalaran dan Logika' => 15,
    ];

    public const SUBJECT_DOMAIN_MAP = [
        'Matematika' => 'numerasi',
        'Bahasa Indonesia' => 'literasi',
        'IPAS' => 'sains',
        'Bahasa Inggris' => 'bahasa_inggris',
        'Pendidikan Pancasila' => 'karakter_sosial',
        'Penalaran dan Logika' => 'logika',
    ];

    public const ENRICHMENT_LOWER_GRADE_SUBJECTS = [
        'IPAS',
        'Bahasa Inggris',
    ];

    protected $fillable = [
        'import_batch_id',
        'source_code',
        'grade_level',
        'grade_band',
        'source_question_number',
        'subject',
        'topic',
        'difficulty',
        'skill_domain',
        'question_text',
        'option_a',
        'option_b',
        'option_c',
        'option_d',
        'correct_option',
        'explanation',
        'review_status',
        'is_active',
        'is_enrichment',
        'quality_flags',
        'review_notes',
        'reviewed_by',
        'reviewed_at',
        'content_hash',
    ];

    /**
     * Never leak answer keys or explanations by default if serialized directly.
     * Admin & post-submit review serializers explicitly opt in.
     */
    protected $hidden = [
        'correct_option',
        'explanation',
    ];

    protected function casts(): array
    {
        return [
            'grade_level' => 'integer',
            'source_question_number' => 'integer',
            'is_active' => 'boolean',
            'is_enrichment' => 'boolean',
            'quality_flags' => 'array',
            'reviewed_at' => 'datetime',
        ];
    }

    public function importBatch(): BelongsTo
    {
        return $this->belongsTo(QuestionBankImportBatch::class, 'import_batch_id');
    }

    public function reviewer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'reviewed_by');
    }

    public function scopePublishedForChild(Builder $query): Builder
    {
        return $query
            ->where('is_active', true)
            ->where('review_status', self::STATUS_ACTIVE);
    }

    public function scopeForExactGrade(Builder $query, int $gradeLevel): Builder
    {
        return $query->where('grade_level', $gradeLevel);
    }

    public static function resolveSkillDomain(string $subject): string
    {
        return self::SUBJECT_DOMAIN_MAP[$subject] ?? 'umum';
    }

    public static function resolveIsEnrichment(int $gradeLevel, string $subject): bool
    {
        return $gradeLevel <= 2 && in_array($subject, self::ENRICHMENT_LOWER_GRADE_SUBJECTS, true);
    }

    public static function computeContentHash(array $fields): string
    {
        $payload = [
            'grade_level' => (int) ($fields['grade_level'] ?? 0),
            'subject' => (string) ($fields['subject'] ?? ''),
            'topic' => (string) ($fields['topic'] ?? ''),
            'difficulty' => (string) ($fields['difficulty'] ?? ''),
            'question_text' => (string) ($fields['question_text'] ?? ''),
            'option_a' => (string) ($fields['option_a'] ?? ''),
            'option_b' => (string) ($fields['option_b'] ?? ''),
            'option_c' => (string) ($fields['option_c'] ?? ''),
            'option_d' => (string) ($fields['option_d'] ?? ''),
            'correct_option' => strtoupper((string) ($fields['correct_option'] ?? '')),
            'explanation' => (string) ($fields['explanation'] ?? ''),
        ];

        return hash('sha256', json_encode($payload, JSON_UNESCAPED_UNICODE));
    }

    public function optionsMap(): array
    {
        return [
            'A' => $this->option_a,
            'B' => $this->option_b,
            'C' => $this->option_c,
            'D' => $this->option_d,
        ];
    }

    public function optionText(string $letter): string
    {
        return $this->optionsMap()[strtoupper($letter)] ?? '';
    }

    public function toAdminArray(bool $includeSecrets = true): array
    {
        $data = [
            'id' => $this->id,
            'import_batch_id' => $this->import_batch_id,
            'source_code' => $this->source_code,
            'grade_level' => $this->grade_level,
            'grade_band' => $this->grade_band,
            'source_question_number' => $this->source_question_number,
            'code' => sprintf('K%d-#%d', $this->grade_level, $this->source_question_number),
            'subject' => $this->subject,
            'topic' => $this->topic,
            'difficulty' => $this->difficulty,
            'skill_domain' => $this->skill_domain,
            'question_text' => $this->question_text,
            'options' => [
                ['key' => 'A', 'text' => $this->option_a],
                ['key' => 'B', 'text' => $this->option_b],
                ['key' => 'C', 'text' => $this->option_c],
                ['key' => 'D', 'text' => $this->option_d],
            ],
            'option_a' => $this->option_a,
            'option_b' => $this->option_b,
            'option_c' => $this->option_c,
            'option_d' => $this->option_d,
            'review_status' => $this->trashed() ? self::STATUS_ARCHIVED : $this->review_status,
            'is_active' => $this->trashed() ? false : $this->is_active,
            'is_archived' => $this->trashed() || $this->review_status === self::STATUS_ARCHIVED,
            'is_enrichment' => $this->is_enrichment,
            'quality_flags' => $this->quality_flags ?? [],
            'has_hard_flags' => collect($this->quality_flags ?? [])->contains(
                fn ($f) => ($f['severity'] ?? '') === 'error'
            ),
            'review_notes' => $this->review_notes,
            'reviewed_by' => $this->reviewed_by,
            'reviewed_at' => $this->reviewed_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
            'deleted_at' => $this->deleted_at?->toIso8601String(),
        ];

        if ($includeSecrets) {
            $data['correct_option'] = $this->correct_option;
            $data['explanation'] = $this->explanation;
        }

        return $data;
    }
}
