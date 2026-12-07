<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class InterestExplorationQuestion extends Model
{
    use HasFactory, SoftDeletes;

    public const SOURCE_VERSION = 'PDF_V1_132';

    public const RESPONSE_VERY_INTERESTED = 'very_interested';
    public const RESPONSE_INTERESTED = 'interested';
    public const RESPONSE_UNKNOWN = 'unknown_not_tried';
    public const RESPONSE_NOT_INTERESTED = 'not_interested';

    /**
     * Authoritative server-side response mapping (PDF p.2 & Prompt Bagian 5).
     * Weights are NEVER exposed to Child Mode as manipulative scoring source.
     */
    public const RESPONSE_SCALE = [
        self::RESPONSE_VERY_INTERESTED => [
            'code' => self::RESPONSE_VERY_INTERESTED,
            'label' => 'Sangat ingin mencoba',
            'kid_short' => 'Sangat Ingin!',
            'description' => 'Anak menunjukkan ketertarikan kuat pada aktivitas tersebut.',
            'score' => 3,
            'is_scored' => true,
            'emoji' => '🌟',
            'sort_order' => 1,
        ],
        self::RESPONSE_INTERESTED => [
            'code' => self::RESPONSE_INTERESTED,
            'label' => 'Tertarik mencoba',
            'kid_short' => 'Tertarik',
            'description' => 'Anak menunjukkan ketertarikan dan bersedia mencoba.',
            'score' => 2,
            'is_scored' => true,
            'emoji' => '😊',
            'sort_order' => 2,
        ],
        self::RESPONSE_UNKNOWN => [
            'code' => self::RESPONSE_UNKNOWN,
            'label' => 'Belum tahu / belum pernah mencoba',
            'kid_short' => 'Belum Pernah Coba',
            'description' => 'Pengalaman atau informasi anak belum cukup. Tidak dihitung sebagai nilai 0 atau minat rendah.',
            'score' => null,
            'is_scored' => false,
            'emoji' => '🤔',
            'sort_order' => 3,
        ],
        self::RESPONSE_NOT_INTERESTED => [
            'code' => self::RESPONSE_NOT_INTERESTED,
            'label' => 'Belum tertarik saat ini',
            'kid_short' => 'Belum Tertarik',
            'description' => 'Anak belum tertarik pada aktivitas itu saat ini. Bukan bukti anak tidak mampu.',
            'score' => 0,
            'is_scored' => true,
            'emoji' => '🙂',
            'sort_order' => 4,
        ],
    ];

    public const ALLOWED_BANDS = [
        ChildProfile::BAND_1_2,
        ChildProfile::BAND_3_4,
        ChildProfile::BAND_5_6,
    ];

    protected $fillable = [
        'domain_id',
        'code',
        'grade_band',
        'item_number',
        'question_text',
        'response_options',
        'related_riasec_codes',
        'source_version',
        'is_active',
        'sort_order',
        'updated_by',
    ];

    protected function casts(): array
    {
        return [
            'domain_id' => 'integer',
            'item_number' => 'integer',
            'response_options' => 'array',
            'related_riasec_codes' => 'array',
            'is_active' => 'boolean',
            'sort_order' => 'integer',
        ];
    }

    public function domain(): BelongsTo
    {
        return $this->belongsTo(InterestExplorationDomain::class, 'domain_id');
    }

    public function editor(): BelongsTo
    {
        return $this->belongsTo(User::class, 'updated_by');
    }

    public function answers(): HasMany
    {
        return $this->hasMany(InterestExplorationAnswer::class, 'question_id');
    }

    /**
     * Sanitized options for Child Mode (WITHOUT internal numeric score weights).
     *
     * @return array<int, array<string, mixed>>
     */
    public static function kidResponseOptions(): array
    {
        $items = [];
        foreach (self::RESPONSE_SCALE as $opt) {
            $items[] = [
                'code' => $opt['code'],
                'label' => $opt['label'],
                'kid_short' => $opt['kid_short'],
                'emoji' => $opt['emoji'],
                'sort_order' => $opt['sort_order'],
            ];
        }

        return $items;
    }

    /**
     * Full options including authoritative internal mapping for Admin Dashboard.
     *
     * @return array<int, array<string, mixed>>
     */
    public static function adminResponseOptions(): array
    {
        return array_values(self::RESPONSE_SCALE);
    }

    public static function allowedResponseCodes(): array
    {
        return array_keys(self::RESPONSE_SCALE);
    }

    public static function resolveScore(string $responseCode): ?int
    {
        if (! array_key_exists($responseCode, self::RESPONSE_SCALE)) {
            return null;
        }

        return self::RESPONSE_SCALE[$responseCode]['score'];
    }

    public static function resolveLabel(string $responseCode): string
    {
        return self::RESPONSE_SCALE[$responseCode]['label'] ?? $responseCode;
    }
}
