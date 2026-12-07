<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class InterestExplorationDomain extends Model
{
    use HasFactory;

    public const GROUP_RIASEC = 'riasec';
    public const GROUP_CONTEXT = 'context_extension';

    public const RIASEC_CODES = ['REA', 'INV', 'ART', 'SOC', 'ENT', 'CON'];
    public const CONTEXT_CODES = ['ALM', 'OLA', 'DIG', 'KES', 'BUD'];

    protected $fillable = [
        'code',
        'name',
        'short_name',
        'kid_label',
        'domain_group',
        'related_riasec_codes',
        'mapped_home_interest_code',
        'mapped_home_category_codes',
        'description',
        'parent_guidance',
        'sample_activities',
        'icon_key',
        'color_hex',
        'sort_order',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'related_riasec_codes' => 'array',
            'mapped_home_category_codes' => 'array',
            'sample_activities' => 'array',
            'sort_order' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function questions(): HasMany
    {
        return $this->hasMany(InterestExplorationQuestion::class, 'domain_id');
    }

    public function careers(): BelongsToMany
    {
        return $this->belongsToMany(
            Career::class,
            'career_interest_exploration_domain',
            'domain_id',
            'career_id'
        )->withPivot('relevance_weight')->withTimestamps();
    }

    public function isRiasec(): bool
    {
        return $this->domain_group === self::GROUP_RIASEC;
    }

    public function toPublicArray(): array
    {
        return [
            'id' => $this->id,
            'code' => $this->code,
            'name' => $this->name,
            'short_name' => $this->short_name,
            'kid_label' => $this->kid_label,
            'domain_group' => $this->domain_group,
            'domain_group_label' => $this->isRiasec()
                ? 'Kerangka Dasar RIASEC'
                : 'Konteks Eksplorasi Tambahan (Bukan RIASEC Baru)',
            'related_riasec_codes' => $this->related_riasec_codes ?? [],
            'mapped_home_interest_code' => $this->mapped_home_interest_code,
            'mapped_home_category_codes' => $this->mapped_home_category_codes ?? [],
            'description' => $this->description,
            'parent_guidance' => $this->parent_guidance,
            'icon_key' => $this->icon_key,
            'color_hex' => $this->color_hex,
            'sort_order' => $this->sort_order,
            'is_active' => $this->is_active,
        ];
    }
}
