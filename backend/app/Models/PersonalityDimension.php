<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class PersonalityDimension extends Model
{
    use HasFactory;

    public const CODE_SOCIAL = 'SOCIAL_INTERACTION';
    public const CODE_NEW_SITUATIONS = 'NEW_SITUATIONS';
    public const CODE_ACTIVITY_ENERGY = 'ACTIVITY_ENERGY';
    public const CODE_INDEPENDENCE = 'INDEPENDENCE_TEAMWORK';
    public const CODE_CHALLENGE = 'CHALLENGE_RESPONSE';
    public const CODE_EMOTION = 'EMOTION_EXPRESSION';

    public const VALID_SOCIAL_SIGNALS = [
        'introvert_leaning',
        'extrovert_leaning',
        'balanced',
        'situational',
    ];

    public const TENDENCY_CATALOG = [
        self::CODE_SOCIAL => [
            'quiet_solo' => 'Nyaman Beraktivitas Sendiri',
            'small_group' => 'Nyaman di Kelompok Kecil',
            'social_group' => 'Antusias di Kelompok Besar',
            'situational_social' => 'Bergantung pada Situasi & Suasana',
        ],
        self::CODE_NEW_SITUATIONS => [
            'observe_first' => 'Mengamati Terlebih Dahulu',
            'try_directly' => 'Langsung Mencoba Hal Baru',
            'ask_first' => 'Bertanya Sebelum Memulai',
            'need_companion' => 'Nyaman Ditemani di Awal',
        ],
        self::CODE_ACTIVITY_ENERGY => [
            'calm_focused' => 'Menyukai Aktivitas Tenang',
            'active_movement' => 'Menyukai Aktivitas Aktif & Bergerak',
            'hands_on_explore' => 'Menyukai Eksplorasi Langsung',
            'balanced_energy' => 'Kombinasi Aktif dan Tenang',
        ],
        self::CODE_INDEPENDENCE => [
            'self_initiated' => 'Nyaman Bekerja Mandiri',
            'collaborative' => 'Senang Bekerja Sama dengan Teman',
            'share_tasks' => 'Nyaman Berbagi Tugas Bertahap',
            'guided_flexible' => 'Fleksibel Mandiri atau Dibantu',
        ],
        self::CODE_CHALLENGE => [
            'try_alternatives' => 'Mencoba Cara Lain Secara Mandiri',
            'ask_guidance' => 'Meminta Petunjuk atau Bantuan',
            'break_into_steps' => 'Membagi Menjadi Langkah Kecil',
            'take_short_pause' => 'Mengambil Jeda Lalu Melanjutkan',
        ],
        self::CODE_EMOTION => [
            'share_verbally' => 'Bercerita ke Orang Dipercaya',
            'express_creatively' => 'Mengekspresikan Lewat Gambar/Tulisan',
            'calm_down_first' => 'Menenangkan Diri Terlebih Dahulu',
            'seek_presence' => 'Meminta Ditemani Saat Kesulitan',
        ],
    ];

    protected $fillable = [
        'code',
        'name',
        'kid_label',
        'description',
        'parent_note',
        'non_diagnostic_note',
        'icon_key',
        'color_hex',
        'sort_order',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'sort_order' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function questions(): HasMany
    {
        return $this->hasMany(PersonalityQuestion::class, 'dimension_id')->orderBy('sort_order');
    }

    public static function validTendenciesFor(string $dimensionCode): array
    {
        return array_keys(self::TENDENCY_CATALOG[$dimensionCode] ?? []);
    }

    public static function tendencyLabelFor(string $dimensionCode, string $tendencyCode): string
    {
        return self::TENDENCY_CATALOG[$dimensionCode][$tendencyCode] ?? $tendencyCode;
    }
}
