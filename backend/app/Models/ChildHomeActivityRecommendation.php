<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ChildHomeActivityRecommendation extends Model
{
    use HasFactory;

    public const MODE_PERSONALIZED = 'personalized';
    public const MODE_INITIAL_EXPLORATION = 'initial_exploration';

    public const OBSERVATION_DISCLAIMER = 'Indikator pengamatan ini adalah bahan refleksi sederhana untuk memahami kenyamanan dan ketertarikan anak saat beraktivitas, bukan alat diagnosis, penilaian psikologis, ataupun label permanen.';

    protected $fillable = [
        'parent_recommendation_id',
        'child_profile_id',
        'template_id',
        'rank_order',
        'recommendation_mode',
        'priority_label',
        'priority_score',
        'category_code',
        'category_name',
        'title',
        'reason',
        'potentials_explored',
        'benefit_explanation',
        'materials',
        'steps',
        'duration_label',
        'parent_role',
        'observation_points',
        'observation_disclaimer',
        'safety_notes',
        'grade_level_snapshot',
        'grade_band_snapshot',
        'data_sources',
        'batch_key',
        'generated_at',
    ];

    protected function casts(): array
    {
        return [
            'rank_order' => 'integer',
            'priority_score' => 'float',
            'potentials_explored' => 'array',
            'materials' => 'array',
            'steps' => 'array',
            'parent_role' => 'array',
            'observation_points' => 'array',
            'grade_level_snapshot' => 'integer',
            'data_sources' => 'array',
            'generated_at' => 'datetime',
        ];
    }

    public function child(): BelongsTo
    {
        return $this->belongsTo(ChildProfile::class, 'child_profile_id');
    }

    public function parentRecommendation(): BelongsTo
    {
        return $this->belongsTo(ParentRecommendation::class, 'parent_recommendation_id');
    }

    public function template(): BelongsTo
    {
        return $this->belongsTo(HomeActivityTemplate::class, 'template_id');
    }

    public function toApiArray(): array
    {
        $catMeta = HomeActivityTemplate::CATEGORIES[$this->category_code] ?? null;

        return [
            'id' => $this->id,
            'template_id' => $this->template_id,
            'child_profile_id' => $this->child_profile_id,
            'rank_order' => $this->rank_order,
            'recommendation_mode' => $this->recommendation_mode,
            'is_initial_exploration' => $this->recommendation_mode === self::MODE_INITIAL_EXPLORATION,
            'priority_label' => $this->priority_label,
            'priority_score' => $this->priority_score,
            'category_code' => $this->category_code,
            'category_name' => $this->category_name,
            'category_icon' => $catMeta['icon_key'] ?? 'home_work',
            'category_color' => $catMeta['color_hex'] ?? '#2563EB',
            'title' => $this->title,
            // Backward-compatible summary key used by ChildProgressReportService
            'activity' => "{$this->title} ({$this->duration_label}): {$this->reason}",
            'reason' => $this->reason,
            'potentials_explored' => $this->potentials_explored ?? [],
            'benefit_explanation' => $this->benefit_explanation,
            'materials' => $this->materials ?? [],
            'steps' => $this->steps ?? [],
            'duration_label' => $this->duration_label,
            'parent_role' => $this->parent_role ?? [],
            'observation_points' => $this->observation_points ?? [],
            'observation_disclaimer' => $this->observation_disclaimer ?: self::OBSERVATION_DISCLAIMER,
            'safety_notes' => $this->safety_notes,
            'grade_level_snapshot' => $this->grade_level_snapshot,
            'grade_band_snapshot' => $this->grade_band_snapshot,
            'data_sources' => $this->data_sources ?? [],
            'generated_at' => $this->generated_at?->toIso8601String(),
        ];
    }
}
