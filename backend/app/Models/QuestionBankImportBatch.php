<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class QuestionBankImportBatch extends Model
{
    use HasFactory;

    protected $fillable = [
        'source_code',
        'file_name',
        'file_sha256',
        'total_rows',
        'inserted_count',
        'updated_count',
        'skipped_count',
        'flagged_count',
        'error_count',
        'validation_report',
        'imported_by',
        'imported_at',
    ];

    protected function casts(): array
    {
        return [
            'total_rows' => 'integer',
            'inserted_count' => 'integer',
            'updated_count' => 'integer',
            'skipped_count' => 'integer',
            'flagged_count' => 'integer',
            'error_count' => 'integer',
            'validation_report' => 'array',
            'imported_at' => 'datetime',
        ];
    }

    public function importer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'imported_by');
    }

    public function questions(): HasMany
    {
        return $this->hasMany(AbilityBankQuestion::class, 'import_batch_id');
    }
}
