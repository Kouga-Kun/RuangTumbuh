<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class InterestCategory extends Model
{
    use HasFactory;

    protected $fillable = [
        'code',
        'name',
        'kid_label',
        'description',
        'parent_explanation',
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

    public function careers(): BelongsToMany
    {
        return $this->belongsToMany(Career::class, 'career_interest_category')
            ->withTimestamps();
    }

    public function guides(): HasMany
    {
        return $this->hasMany(ParentGuide::class, 'interest_category_id');
    }
}
