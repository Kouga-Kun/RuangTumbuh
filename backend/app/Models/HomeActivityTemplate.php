<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

class HomeActivityTemplate extends Model
{
    use HasFactory, SoftDeletes;

    public const CATEGORY_ART_STUDIO = 'ART_STUDIO';
    public const CATEGORY_BUILD_DESIGN = 'BUILD_DESIGN';
    public const CATEGORY_SCIENCE_NATURE = 'SCIENCE_NATURE';
    public const CATEGORY_DAILY_MATH = 'DAILY_MATH';
    public const CATEGORY_STORY_ROLEPLAY = 'STORY_ROLEPLAY';
    public const CATEGORY_COOP_GAMES = 'COOP_GAMES';
    public const CATEGORY_INDEPENDENCE = 'INDEPENDENCE';

    public const CATEGORIES = [
        self::CATEGORY_ART_STUDIO => [
            'code' => self::CATEGORY_ART_STUDIO,
            'name' => 'Studio Seni dan Kreativitas',
            'icon_key' => 'palette',
            'color_hex' => '#9333EA',
            'default_interests' => ['ART'],
            'default_skills' => ['SPATIAL'],
        ],
        self::CATEGORY_BUILD_DESIGN => [
            'code' => self::CATEGORY_BUILD_DESIGN,
            'name' => 'Membangun dan Merancang',
            'icon_key' => 'construction',
            'color_hex' => '#D97706',
            'default_interests' => ['MAKER', 'LOGIC'],
            'default_skills' => ['SPATIAL', 'LOGIC'],
        ],
        self::CATEGORY_SCIENCE_NATURE => [
            'code' => self::CATEGORY_SCIENCE_NATURE,
            'name' => 'Eksperimen Sains dan Alam',
            'icon_key' => 'science',
            'color_hex' => '#0D9488',
            'default_interests' => ['NATURE'],
            'default_skills' => ['LOGIC'],
        ],
        self::CATEGORY_DAILY_MATH => [
            'code' => self::CATEGORY_DAILY_MATH,
            'name' => 'Matematika dalam Kehidupan Sehari-hari',
            'icon_key' => 'calculate',
            'color_hex' => '#2563EB',
            'default_interests' => ['LOGIC'],
            'default_skills' => ['NUMERACY', 'LOGIC'],
        ],
        self::CATEGORY_STORY_ROLEPLAY => [
            'code' => self::CATEGORY_STORY_ROLEPLAY,
            'name' => 'Bercerita dan Bermain Peran',
            'icon_key' => 'menu_book',
            'color_hex' => '#EA580C',
            'default_interests' => ['STORY', 'ART'],
            'default_skills' => ['LITERACY'],
        ],
        self::CATEGORY_COOP_GAMES => [
            'code' => self::CATEGORY_COOP_GAMES,
            'name' => 'Permainan Kerja Sama',
            'icon_key' => 'diversity_3',
            'color_hex' => '#10B981',
            'default_interests' => ['SOCIAL'],
            'default_skills' => ['LITERACY', 'LOGIC'],
        ],
        self::CATEGORY_INDEPENDENCE => [
            'code' => self::CATEGORY_INDEPENDENCE,
            'name' => 'Proyek Kemandirian Anak',
            'icon_key' => 'checklist',
            'color_hex' => '#0F766E',
            'default_interests' => ['SOCIAL', 'MAKER', 'NATURE'],
            'default_skills' => ['LOGIC', 'NUMERACY'],
        ],
    ];

    protected $fillable = [
        'code',
        'category_code',
        'category_name',
        'grade_band',
        'title',
        'short_description',
        'primary_interest_codes',
        'primary_skill_domains',
        'potentials_explored',
        'benefit_explanation',
        'materials',
        'steps',
        'duration_label',
        'parent_role',
        'observation_points',
        'safety_notes',
        'default_reason',
        'sort_order',
        'is_active',
        'created_by',
    ];

    protected function casts(): array
    {
        return [
            'primary_interest_codes' => 'array',
            'primary_skill_domains' => 'array',
            'potentials_explored' => 'array',
            'materials' => 'array',
            'steps' => 'array',
            'parent_role' => 'array',
            'observation_points' => 'array',
            'sort_order' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public static function categoryCodes(): array
    {
        return array_keys(self::CATEGORIES);
    }

    public static function categoryNameFor(string $code): string
    {
        return self::CATEGORIES[$code]['name'] ?? $code;
    }
}
