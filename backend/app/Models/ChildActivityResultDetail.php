<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ChildActivityResultDetail extends Model
{
    use HasFactory;

    protected $fillable = [
        'result_id',
        'domain_code',
        'domain_name',
        'raw_score',
        'max_score',
        'normalized_score',
        'rank',
        'interpretation',
    ];

    protected function casts(): array
    {
        return [
            'raw_score' => 'float',
            'max_score' => 'float',
            'normalized_score' => 'float',
            'rank' => 'integer',
        ];
    }

    public function result(): BelongsTo
    {
        return $this->belongsTo(ChildActivityResult::class, 'result_id');
    }
}
