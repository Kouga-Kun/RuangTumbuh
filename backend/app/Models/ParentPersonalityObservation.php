<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

class ParentPersonalityObservation extends Model
{
    use HasFactory, SoftDeletes;

    public const VALID_CONTEXTS = ['rumah', 'sekolah', 'lingkungan_baru', 'bermain', 'lainnya'];

    protected $fillable = [
        'child_profile_id',
        'parent_user_id',
        'dimension_code',
        'context_setting',
        'observed_tags',
        'notes',
        'observed_on',
    ];

    protected function casts(): array
    {
        return [
            'observed_tags' => 'array',
            'observed_on' => 'date:Y-m-d',
        ];
    }

    public function child(): BelongsTo
    {
        return $this->belongsTo(ChildProfile::class, 'child_profile_id');
    }

    public function parent(): BelongsTo
    {
        return $this->belongsTo(User::class, 'parent_user_id');
    }

    public function toApiArray(): array
    {
        return [
            'id' => $this->id,
            'child_profile_id' => $this->child_profile_id,
            'parent_user_id' => $this->parent_user_id,
            'source_type' => 'parent_observation',
            'source_label' => 'Catatan Pengamatan Orang Tua (Terpisah dari Jawaban Anak)',
            'dimension_code' => $this->dimension_code,
            'context_setting' => $this->context_setting,
            'observed_tags' => $this->observed_tags ?? [],
            'notes' => $this->notes ?? '',
            'observed_on' => $this->observed_on?->format('Y-m-d'),
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}
