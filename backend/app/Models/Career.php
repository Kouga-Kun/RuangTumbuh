<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class Career extends Model
{
    use HasFactory, SoftDeletes;

    public const STANDARD_CATEGORIES = [
        'Kesehatan dan Kedokteran',
        'Sains dan Penelitian',
        'Teknologi dan Digital',
        'Seni dan Kreativitas',
        'Pendidikan dan Pengetahuan',
        'Alam dan Lingkungan',
        'Olahraga',
        'Transportasi dan Rekayasa',
        'Kuliner dan Makanan',
        'Pertanian dan Peternakan',
        'Sosial dan Kemanusiaan',
        'Keamanan dan Pelayanan Publik',
        'Bisnis dan Kewirausahaan',
        'Budaya dan Bahasa',
    ];

    public const ILLUSTRATION_KEYS = [
        'doctor',
        'science',
        'space',
        'tech',
        'code',
        'robot',
        'art',
        'music',
        'camera',
        'film',
        'teacher',
        'book',
        'nature',
        'ocean',
        'pet',
        'sport',
        'plane',
        'train',
        'ship',
        'build',
        'cooking',
        'farm',
        'social',
        'safety',
        'fire',
        'business',
        'museum',
        'language',
        'star',
        'compass',
        'logic',
    ];

    protected $fillable = [
        'slug',
        'title',
        'kid_friendly_title',
        'category',
        'secondary_categories',
        'description',
        'kid_friendly_description',
        'short_description',
        'purpose',
        'who_they_help',
        'workplace',
        'work_environment_examples',
        'tools_used',
        'kid_fun_facts',
        'kid_daily_activities',
        'exploration_activities',
        'grade_band_content',
        'illustration_key',
        'image_url',
        'audio_url',
        'min_grade_level',
        'is_kid_visible',
        'catalog_batch',
        'responsibilities',
        'required_skills',
        'soft_skills',
        'related_subjects',
        'education_requirements',
        'career_path',
        'growth_outlook',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'secondary_categories' => 'array',
            'work_environment_examples' => 'array',
            'tools_used' => 'array',
            'responsibilities' => 'array',
            'required_skills' => 'array',
            'soft_skills' => 'array',
            'related_subjects' => 'array',
            'career_path' => 'array',
            'kid_fun_facts' => 'array',
            'kid_daily_activities' => 'array',
            'exploration_activities' => 'array',
            'grade_band_content' => 'array',
            'min_grade_level' => 'integer',
            'is_kid_visible' => 'boolean',
            'is_active' => 'boolean',
        ];
    }

    public function interestCategories(): BelongsToMany
    {
        return $this->belongsToMany(InterestCategory::class, 'career_interest_category')
            ->withTimestamps();
    }

    public function interestExplorationDomains(): BelongsToMany
    {
        return $this->belongsToMany(
            InterestExplorationDomain::class,
            'career_interest_exploration_domain',
            'career_id',
            'domain_id'
        )->withPivot('relevance_weight')->withTimestamps();
    }

    public function favoritedByChildren(): BelongsToMany
    {
        return $this->belongsToMany(ChildProfile::class, 'child_favorite_careers')->withTimestamps();
    }

    public function childExplorations(): HasMany
    {
        return $this->hasMany(ChildCareerExploration::class, 'career_id');
    }

    /**
     * Format ringkas & adaptif usia untuk kartu profesi Child Mode.
     */
    public function toChildCardArray(string $gradeBand, bool $isFavorited = false, ?ChildCareerExploration $exploration = null): array
    {
        $bandData = $this->resolveGradeBandContent($gradeBand);
        $displayTitle = $this->kid_friendly_title ?: $this->title;
        $shortDesc = $bandData['summary']
            ?? $this->short_description
            ?? $this->kid_friendly_description
            ?? $this->description;

        return [
            'id' => $this->id,
            'slug' => $this->slug,
            'title' => $displayTitle,
            'original_title' => $this->title,
            'category' => $this->category,
            'secondary_categories' => $this->secondary_categories ?? [],
            'short_description' => $shortDesc,
            'description' => $this->kid_friendly_description ?: $this->description,
            'purpose' => $this->purpose,
            'workplace' => $this->workplace,
            'fun_facts' => $this->kid_fun_facts ?? [],
            'daily_activities' => $this->kid_daily_activities ?? [],
            'illustration_key' => $this->illustration_key ?: 'star',
            'image_url' => $this->image_url,
            'audio_url' => $this->audio_url,
            'min_grade_level' => $this->min_grade_level,
            'grade_band' => $gradeBand,
            'is_active' => (bool) $this->is_active,
            'is_kid_visible' => (bool) $this->is_kid_visible,
            'is_favorited' => $isFavorited,
            'view_count' => $exploration?->view_count ?? 0,
            'last_viewed_at' => $exploration?->last_viewed_at?->toIso8601String(),
            'tried_activities_count' => is_array($exploration?->tried_activities) ? count($exploration->tried_activities) : 0,
            'interest_categories' => $this->relationLoaded('interestCategories') ? $this->interestCategories : [],
            'interest_domains' => $this->formatDomains(),
        ];
    }

    /**
     * Format detail lengkap (13 bagian + "Ayo Coba Mengenal Profesi Ini!") adaptif untuk kelas 1-2, 3-4, atau 5-6.
     */
    public function toChildDetailArray(string $gradeBand, bool $isFavorited = false, ?ChildCareerExploration $exploration = null): array
    {
        $card = $this->toChildCardArray($gradeBand, $isFavorited, $exploration);
        $bandData = $this->resolveGradeBandContent($gradeBand);
        $activities = $this->exploration_activities ?? [];
        $tried = is_array($exploration?->tried_activities) ? $exploration->tried_activities : [];

        $adaptedActivities = [];
        foreach ($activities as $idx => $act) {
            if (! is_array($act)) {
                continue;
            }
            $key = (string) ($act['key'] ?? ('act_'.($idx + 1)));
            $adaptedActivities[] = [
                'key' => $key,
                'title' => (string) ($act['title'] ?? 'Aktivitas Eksplorasi'),
                'description' => (string) ($act['description'] ?? ''),
                'materials' => is_array($act['materials'] ?? null) ? array_values($act['materials']) : [],
                'requires_adult_supervision' => (bool) ($act['requires_adult_supervision'] ?? false),
                'safety_note' => $act['safety_note'] ?? null,
                'grade_bands' => is_array($act['grade_bands'] ?? null) ? array_values($act['grade_bands']) : ['1-2', '3-4', '5-6'],
                'is_tried' => in_array($key, $tried, true),
            ];
        }

        return array_merge($card, [
            'full_description' => $this->description,
            'what_they_do' => $bandData['summary'] ?? ($this->kid_friendly_description ?: $this->description),
            'age_story_or_note' => $bandData['story'] ?? $bandData['daily_highlight'] ?? $bandData['work_challenge'] ?? null,
            'age_spotlight_label' => match ($gradeBand) {
                '1-2' => 'Cerita Singkat',
                '3-4' => 'Yuk Kenali Lebih Dekat',
                default => 'Tantangan & Wawasan Profesi',
            },
            'age_prompt_label' => match ($gradeBand) {
                '1-2' => 'Coba Cepat Yuk!',
                '3-4' => 'Tantangan Seru',
                default => 'Proyek Mini Eksplorasi',
            },
            'age_prompt_text' => $bandData['simple_activity'] ?? $bandData['challenge'] ?? $bandData['mini_project'] ?? null,
            'who_they_help' => $this->who_they_help,
            'work_environment_examples' => $this->work_environment_examples ?? [],
            'tools_used' => $this->tools_used ?? [],
            'responsibilities' => $this->responsibilities ?? [],
            'required_skills' => $this->required_skills ?? [],
            'soft_skills' => $this->soft_skills ?? [],
            'related_subjects' => $this->related_subjects ?? [],
            'exploration_activities' => $adaptedActivities,
            'tried_activities' => $tried,
            'growth_outlook' => $this->growth_outlook,
            'grade_band_label' => match ($gradeBand) {
                '1-2' => 'Penjelasan Ramah Kelas 1–2 SD',
                '3-4' => 'Penjelasan Eksploratif Kelas 3–4 SD',
                default => 'Penjelasan Mendalam Kelas 5–6 SD',
            },
        ]);
    }

    public function resolveGradeBandContent(string $gradeBand): array
    {
        $all = is_array($this->grade_band_content) ? $this->grade_band_content : [];
        if (isset($all[$gradeBand]) && is_array($all[$gradeBand])) {
            return $all[$gradeBand];
        }

        $displayTitle = $this->kid_friendly_title ?: $this->title;
        $base = $this->short_description ?: ($this->kid_friendly_description ?: $this->description);

        return match ($gradeBand) {
            '1-2' => [
                'summary' => "{$displayTitle} adalah pekerjaan seru di bidang {$this->category}. {$base}",
                'story' => "Setiap hari, {$displayTitle} bekerja dengan gembira untuk membantu banyak orang.",
                'simple_activity' => "Gambarlah benda atau tempat kerja milik seorang {$displayTitle}!",
            ],
            '3-4' => [
                'summary' => $base,
                'daily_highlight' => $this->purpose ?: "Membantu masyarakat melalui keahlian di bidang {$this->category}.",
                'challenge' => "Ceritakan kepada orang tuamu 3 hal menarik tentang pekerjaan {$displayTitle}.",
            ],
            default => [
                'summary' => $this->kid_friendly_description ?: $this->description,
                'work_challenge' => "Menjaga ketelitian, kerja sama tim, dan terus belajar hal baru di bidang {$this->category}.",
                'mini_project' => "Buat catatan mini berisi tugas, alat kerja, dan manfaat profesi {$displayTitle} bagi lingkungan sekitar.",
            ],
        };
    }

    public function formatDomains(): array
    {
        if (! $this->relationLoaded('interestExplorationDomains')) {
            return [];
        }

        return $this->interestExplorationDomains
            ->sortByDesc(static fn (InterestExplorationDomain $d) => (int) ($d->pivot?->relevance_weight ?? 2))
            ->values()
            ->map(static fn (InterestExplorationDomain $d) => [
                'id' => $d->id,
                'code' => $d->code,
                'name' => $d->name,
                'short_name' => $d->short_name,
                'kid_label' => $d->kid_label,
                'domain_group' => $d->domain_group,
                'color_hex' => $d->color_hex,
                'relevance_weight' => (int) ($d->pivot?->relevance_weight ?? 2),
            ])
            ->all();
    }
}
