<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

class Achievement extends Model
{
    use HasFactory;

    protected $fillable = [
        'code',
        'title',
        'description',
        'icon_key',
        'color_hex',
        'criteria_type',
        'criteria_threshold',
        'stars_bonus',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'criteria_threshold' => 'integer',
            'stars_bonus' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function children(): BelongsToMany
    {
        return $this->belongsToMany(ChildProfile::class, 'child_achievements')
            ->withPivot('unlocked_at')
            ->withTimestamps();
    }
}
