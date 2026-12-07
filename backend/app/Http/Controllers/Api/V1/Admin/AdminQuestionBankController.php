<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\AbilityBankAnswer;
use App\Models\AbilityBankQuestion;
use App\Models\AdminAuditLog;
use App\Models\ChildProfile;
use App\Models\QuestionBankImportBatch;
use App\Services\QuestionBankCsvImportService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;
use Throwable;

class AdminQuestionBankController extends Controller
{
    public function __construct(
        private readonly QuestionBankCsvImportService $importer,
    ) {
    }

    public function index(Request $request): JsonResponse
    {
        $statusFilter = (string) $request->query('review_status', 'all');
        $gradeFilter = $request->query('grade_level');
        $subjectFilter = $request->query('subject');
        $topicFilter = $request->query('topic');
        $difficultyFilter = $request->query('difficulty');
        $search = trim((string) $request->query('search', ''));
        $flaggedOnly = $request->boolean('flagged_only', false);
        $perPage = max(5, min(100, (int) $request->integer('per_page', 20)));

        $query = $statusFilter === AbilityBankQuestion::STATUS_ARCHIVED
            ? AbilityBankQuestion::onlyTrashed()
            : ($statusFilter === 'all' ? AbilityBankQuestion::withTrashed() : AbilityBankQuestion::query());

        if (in_array($statusFilter, [
            AbilityBankQuestion::STATUS_DRAFT,
            AbilityBankQuestion::STATUS_NEEDS_REVISION,
            AbilityBankQuestion::STATUS_ACTIVE,
        ], true)) {
            $query->where('review_status', $statusFilter);
        }

        if ($gradeFilter !== null && $gradeFilter !== '' && ctype_digit((string) $gradeFilter)) {
            $query->where('grade_level', (int) $gradeFilter);
        }

        if (is_string($subjectFilter) && trim($subjectFilter) !== '') {
            $query->where('subject', trim($subjectFilter));
        }

        if (is_string($topicFilter) && trim($topicFilter) !== '') {
            $query->where('topic', trim($topicFilter));
        }

        if (is_string($difficultyFilter) && in_array($difficultyFilter, AbilityBankQuestion::ALLOWED_DIFFICULTIES, true)) {
            $query->where('difficulty', $difficultyFilter);
        }

        if ($flaggedOnly) {
            $query->whereNotNull('quality_flags');
        }

        if ($search !== '') {
            $like = '%' . $search . '%';
            $query->where(function ($sub) use ($like, $search) {
                $sub->where('question_text', 'like', $like)
                    ->orWhere('topic', 'like', $like)
                    ->orWhere('subject', 'like', $like)
                    ->orWhere('explanation', 'like', $like)
                    ->orWhere('review_notes', 'like', $like);
                if (ctype_digit($search)) {
                    $sub->orWhere('source_question_number', (int) $search);
                }
            });
        }

        $paginated = $query
            ->orderBy('grade_level')
            ->orderBy('source_question_number')
            ->paginate($perPage);

        $items = collect($paginated->items())
            ->map(fn (AbilityBankQuestion $q) => $q->toAdminArray(includeSecrets: true))
            ->values();

        return response()->json([
            'success' => true,
            'data' => [
                'summary' => $this->buildSummary($gradeFilter, $subjectFilter),
                'items' => $items,
                'meta' => [
                    'current_page' => $paginated->currentPage(),
                    'last_page' => $paginated->lastPage(),
                    'per_page' => $paginated->perPage(),
                    'total' => $paginated->total(),
                ],
            ],
        ]);
    }

    public function batches(): JsonResponse
    {
        $batches = QuestionBankImportBatch::query()
            ->with('importer:id,name,email')
            ->latest('imported_at')
            ->limit(20)
            ->get()
            ->map(fn (QuestionBankImportBatch $b) => [
                'id' => $b->id,
                'source_code' => $b->source_code,
                'file_name' => $b->file_name,
                'file_sha256' => $b->file_sha256,
                'total_rows' => $b->total_rows,
                'inserted_count' => $b->inserted_count,
                'updated_count' => $b->updated_count,
                'skipped_count' => $b->skipped_count,
                'flagged_count' => $b->flagged_count,
                'error_count' => $b->error_count,
                'meets_600_blueprint' => (bool) ($b->validation_report['meets_600_blueprint'] ?? false),
                'imported_by' => $b->importer?->name ?? 'Artisan CLI',
                'imported_at' => $b->imported_at?->toIso8601String(),
            ])
            ->values();

        return response()->json([
            'success' => true,
            'data' => $batches,
        ]);
    }

    public function show(int $id): JsonResponse
    {
        $question = AbilityBankQuestion::withTrashed()
            ->with(['reviewer:id,name', 'importBatch:id,file_name,imported_at'])
            ->findOrFail($id);

        $usageCount = AbilityBankAnswer::query()
            ->where('question_id', $question->id)
            ->count();

        $payload = $question->toAdminArray(includeSecrets: true);
        $payload['reviewer_name'] = $question->reviewer?->name;
        $payload['import_batch'] = $question->importBatch ? [
            'id' => $question->importBatch->id,
            'file_name' => $question->importBatch->file_name,
            'imported_at' => $question->importBatch->imported_at?->toIso8601String(),
        ] : null;
        $payload['usage_stats'] = [
            'answered_count' => $usageCount,
            'snapshot_protected' => true,
        ];

        return response()->json([
            'success' => true,
            'data' => $payload,
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'source_code' => ['nullable', 'string', 'max:80'],
            'grade_level' => ['required', 'integer', 'min:1', 'max:6'],
            'source_question_number' => ['nullable', 'integer', 'min:1'],
            'subject' => ['required', 'string', 'max:80'],
            'topic' => ['required', 'string', 'max:160'],
            'difficulty' => ['required', 'string', Rule::in(AbilityBankQuestion::ALLOWED_DIFFICULTIES)],
            'question_text' => ['required', 'string', 'min:5'],
            'option_a' => ['required', 'string', 'min:1'],
            'option_b' => ['required', 'string', 'min:1'],
            'option_c' => ['required', 'string', 'min:1'],
            'option_d' => ['required', 'string', 'min:1'],
            'correct_option' => ['required', 'string', Rule::in(AbilityBankQuestion::ALLOWED_OPTIONS)],
            'explanation' => ['required', 'string', 'min:3'],
            'review_status' => ['nullable', 'string', Rule::in([
                AbilityBankQuestion::STATUS_DRAFT,
                AbilityBankQuestion::STATUS_NEEDS_REVISION,
                AbilityBankQuestion::STATUS_ACTIVE,
            ])],
            'review_notes' => ['nullable', 'string', 'max:1000'],
        ]);

        $this->assertCaseSensitiveDistinctOptions($validated);

        $grade = (int) $validated['grade_level'];
        $sourceCode = trim((string) ($validated['source_code'] ?? AbilityBankQuestion::DEFAULT_SOURCE_CODE));
        if ($sourceCode === '') {
            $sourceCode = AbilityBankQuestion::DEFAULT_SOURCE_CODE;
        }

        $nextNumber = $validated['source_question_number'] ?? (
            (int) AbilityBankQuestion::withTrashed()
                ->where('source_code', $sourceCode)
                ->where('grade_level', $grade)
                ->max('source_question_number') + 1
        );

        $exists = AbilityBankQuestion::withTrashed()
            ->where('source_code', $sourceCode)
            ->where('grade_level', $grade)
            ->where('source_question_number', $nextNumber)
            ->exists();

        if ($exists) {
            throw ValidationException::withMessages([
                'source_question_number' => ["Nomor soal {$nextNumber} untuk Kelas {$grade} pada sumber {$sourceCode} sudah digunakan."],
            ]);
        }

        $status = $validated['review_status'] ?? AbilityBankQuestion::STATUS_DRAFT;
        $isActive = $status === AbilityBankQuestion::STATUS_ACTIVE;
        $actor = $request->user();

        $question = AbilityBankQuestion::create([
            'source_code' => $sourceCode,
            'grade_level' => $grade,
            'grade_band' => ChildProfile::resolveGradeBand($grade),
            'source_question_number' => $nextNumber,
            'subject' => trim($validated['subject']),
            'topic' => trim($validated['topic']),
            'difficulty' => $validated['difficulty'],
            'skill_domain' => AbilityBankQuestion::resolveSkillDomain(trim($validated['subject'])),
            'question_text' => trim($validated['question_text']),
            'option_a' => trim($validated['option_a']),
            'option_b' => trim($validated['option_b']),
            'option_c' => trim($validated['option_c']),
            'option_d' => trim($validated['option_d']),
            'correct_option' => strtoupper($validated['correct_option']),
            'explanation' => trim($validated['explanation']),
            'review_status' => $status,
            'is_active' => $isActive,
            'is_enrichment' => AbilityBankQuestion::resolveIsEnrichment($grade, trim($validated['subject'])),
            'review_notes' => $validated['review_notes'] ?? null,
            'reviewed_by' => $isActive ? $actor->id : null,
            'reviewed_at' => $isActive ? now() : null,
            'content_hash' => AbilityBankQuestion::computeContentHash($validated),
        ]);

        AdminAuditLog::create([
            'actor_id' => $actor->id,
            'actor_name' => $actor->name,
            'action' => 'question_bank_created',
            'entity_type' => 'ability_bank_question',
            'entity_id' => $question->id,
            'description' => "Menambahkan soal K{$grade}-#{$nextNumber} ({$question->subject}).",
            'new_values' => ['review_status' => $status, 'is_active' => $isActive, 'subject' => $question->subject],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Soal berhasil ditambahkan ke bank soal.',
            'data' => $question->toAdminArray(includeSecrets: true),
        ], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $question = AbilityBankQuestion::withTrashed()->findOrFail($id);

        $validated = $request->validate([
            'subject' => ['sometimes', 'required', 'string', 'max:80'],
            'topic' => ['sometimes', 'required', 'string', 'max:160'],
            'difficulty' => ['sometimes', 'required', 'string', Rule::in(AbilityBankQuestion::ALLOWED_DIFFICULTIES)],
            'question_text' => ['sometimes', 'required', 'string', 'min:5'],
            'option_a' => ['sometimes', 'required', 'string', 'min:1'],
            'option_b' => ['sometimes', 'required', 'string', 'min:1'],
            'option_c' => ['sometimes', 'required', 'string', 'min:1'],
            'option_d' => ['sometimes', 'required', 'string', 'min:1'],
            'correct_option' => ['sometimes', 'required', 'string', Rule::in(AbilityBankQuestion::ALLOWED_OPTIONS)],
            'explanation' => ['sometimes', 'required', 'string', 'min:3'],
            'review_status' => ['sometimes', 'required', 'string', Rule::in(AbilityBankQuestion::ALLOWED_STATUSES)],
            'is_active' => ['sometimes', 'boolean'],
            'review_notes' => ['nullable', 'string', 'max:1000'],
            'clear_hard_flags' => ['sometimes', 'boolean'],
        ]);

        $mergedOptions = [
            'option_a' => trim((string) ($validated['option_a'] ?? $question->option_a)),
            'option_b' => trim((string) ($validated['option_b'] ?? $question->option_b)),
            'option_c' => trim((string) ($validated['option_c'] ?? $question->option_c)),
            'option_d' => trim((string) ($validated['option_d'] ?? $question->option_d)),
        ];
        $this->assertCaseSensitiveDistinctOptions($mergedOptions);

        $oldSnapshot = [
            'question_text' => $question->question_text,
            'correct_option' => $question->correct_option,
            'review_status' => $question->review_status,
            'is_active' => $question->is_active,
        ];

        $nextStatus = $validated['review_status'] ?? $question->review_status;
        if (array_key_exists('is_active', $validated) && ! array_key_exists('review_status', $validated)) {
            $nextStatus = $validated['is_active']
                ? AbilityBankQuestion::STATUS_ACTIVE
                : AbilityBankQuestion::STATUS_DRAFT;
        }
        $nextIsActive = $nextStatus === AbilityBankQuestion::STATUS_ACTIVE;

        $subject = trim((string) ($validated['subject'] ?? $question->subject));
        $flags = $question->quality_flags ?? [];
        if ($request->boolean('clear_hard_flags', false) || $nextStatus === AbilityBankQuestion::STATUS_ACTIVE) {
            // Keep soft informational notes (e.g. cross-grade info), clear hard defect flag once reviewed & approved
            if ($request->boolean('clear_hard_flags', false)) {
                $flags = array_values(array_filter($flags, fn ($f) => ($f['severity'] ?? '') !== 'error'));
            }
        }

        $updatePayload = [
            'subject' => $subject,
            'topic' => trim((string) ($validated['topic'] ?? $question->topic)),
            'difficulty' => $validated['difficulty'] ?? $question->difficulty,
            'skill_domain' => AbilityBankQuestion::resolveSkillDomain($subject),
            'is_enrichment' => AbilityBankQuestion::resolveIsEnrichment($question->grade_level, $subject),
            'question_text' => trim((string) ($validated['question_text'] ?? $question->question_text)),
            'option_a' => $mergedOptions['option_a'],
            'option_b' => $mergedOptions['option_b'],
            'option_c' => $mergedOptions['option_c'],
            'option_d' => $mergedOptions['option_d'],
            'correct_option' => strtoupper((string) ($validated['correct_option'] ?? $question->correct_option)),
            'explanation' => trim((string) ($validated['explanation'] ?? $question->explanation)),
            'review_status' => $nextStatus,
            'is_active' => $nextIsActive,
            'quality_flags' => count($flags) > 0 ? $flags : null,
            'review_notes' => array_key_exists('review_notes', $validated) ? $validated['review_notes'] : $question->review_notes,
            'reviewed_by' => $request->user()->id,
            'reviewed_at' => now(),
        ];

        $updatePayload['content_hash'] = AbilityBankQuestion::computeContentHash(array_merge(
            $updatePayload,
            ['grade_level' => $question->grade_level]
        ));

        DB::transaction(function () use ($question, $updatePayload, $nextStatus): void {
            if ($nextStatus === AbilityBankQuestion::STATUS_ARCHIVED) {
                $question->update($updatePayload);
                if (! $question->trashed()) {
                    $question->delete();
                }
            } else {
                if ($question->trashed()) {
                    $question->restore();
                }
                $question->update($updatePayload);
            }
        });

        $question->refresh();

        AdminAuditLog::create([
            'actor_id' => $request->user()->id,
            'actor_name' => $request->user()->name,
            'action' => 'question_bank_updated',
            'entity_type' => 'ability_bank_question',
            'entity_id' => $question->id,
            'description' => "Memperbarui soal K{$question->grade_level}-#{$question->source_question_number} (status: {$question->review_status}). Riwayat pengerjaan anak tetap memakai snapshot lama.",
            'old_values' => $oldSnapshot,
            'new_values' => [
                'question_text' => $question->question_text,
                'correct_option' => $question->correct_option,
                'review_status' => $question->review_status,
                'is_active' => $question->is_active,
            ],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Perubahan soal tersimpan. Hasil sesi anak sebelumnya tetap aman menggunakan snapshot.',
            'data' => $question->toAdminArray(includeSecrets: true),
        ]);
    }

    public function bulkStatus(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'target_status' => ['required', 'string', Rule::in([
                AbilityBankQuestion::STATUS_ACTIVE,
                AbilityBankQuestion::STATUS_DRAFT,
                AbilityBankQuestion::STATUS_NEEDS_REVISION,
                AbilityBankQuestion::STATUS_ARCHIVED,
            ])],
            'question_ids' => ['nullable', 'array', 'max:600'],
            'question_ids.*' => ['integer', 'min:1'],
            'grade_level' => ['nullable', 'integer', 'min:1', 'max:6'],
            'subject' => ['nullable', 'string', 'max:80'],
            'source_status' => ['nullable', 'string', Rule::in([
                AbilityBankQuestion::STATUS_DRAFT,
                AbilityBankQuestion::STATUS_NEEDS_REVISION,
                AbilityBankQuestion::STATUS_ACTIVE,
                'all',
            ])],
            'include_needs_revision' => ['nullable', 'boolean'],
            'review_notes' => ['nullable', 'string', 'max:500'],
        ]);

        $targetStatus = $validated['target_status'];
        $includeNeedsRevision = (bool) ($validated['include_needs_revision'] ?? false);
        $questionIds = $validated['question_ids'] ?? null;

        $query = AbilityBankQuestion::query();
        if (is_array($questionIds) && count($questionIds) > 0) {
            $query->whereIn('id', $questionIds);
        } else {
            if (! empty($validated['grade_level'])) {
                $query->where('grade_level', (int) $validated['grade_level']);
            }
            if (! empty($validated['subject'])) {
                $query->where('subject', trim((string) $validated['subject']));
            }
            $sourceStatus = $validated['source_status'] ?? (
                $targetStatus === AbilityBankQuestion::STATUS_ACTIVE
                    ? AbilityBankQuestion::STATUS_DRAFT
                    : 'all'
            );
            if ($sourceStatus !== 'all') {
                $query->where('review_status', $sourceStatus);
            }
        }

        $candidates = $query->get();
        $skippedNeedsRevision = 0;
        $toUpdateIds = [];

        foreach ($candidates as $q) {
            if (
                $targetStatus === AbilityBankQuestion::STATUS_ACTIVE
                && $q->review_status === AbilityBankQuestion::STATUS_NEEDS_REVISION
                && ! $includeNeedsRevision
            ) {
                $skippedNeedsRevision++;
                continue;
            }
            $toUpdateIds[] = $q->id;
        }

        $actor = $request->user();
        $now = now();

        DB::transaction(function () use ($toUpdateIds, $targetStatus, $actor, $now, $validated): void {
            if (count($toUpdateIds) === 0) {
                return;
            }

            $updateFields = [
                'review_status' => $targetStatus,
                'is_active' => $targetStatus === AbilityBankQuestion::STATUS_ACTIVE,
                'reviewed_by' => $actor->id,
                'reviewed_at' => $now,
                'updated_at' => $now,
            ];
            if (! empty($validated['review_notes'])) {
                $updateFields['review_notes'] = $validated['review_notes'];
            }

            AbilityBankQuestion::query()
                ->whereIn('id', $toUpdateIds)
                ->update($updateFields);

            if ($targetStatus === AbilityBankQuestion::STATUS_ARCHIVED) {
                AbilityBankQuestion::query()
                    ->whereIn('id', $toUpdateIds)
                    ->delete();
            }
        });

        AdminAuditLog::create([
            'actor_id' => $actor->id,
            'actor_name' => $actor->name,
            'action' => 'question_bank_bulk_status',
            'entity_type' => 'ability_bank_question',
            'entity_id' => null,
            'description' => 'Pembaruan status massal ke ' . $targetStatus . ': ' . count($toUpdateIds) . ' soal diperbarui' . ($skippedNeedsRevision > 0 ? ", {$skippedNeedsRevision} soal needs_revision dilindungi." : '.'),
            'new_values' => [
                'target_status' => $targetStatus,
                'updated_count' => count($toUpdateIds),
                'skipped_needs_revision' => $skippedNeedsRevision,
                'grade_level' => $validated['grade_level'] ?? null,
                'subject' => $validated['subject'] ?? null,
            ],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => $now,
        ]);

        return response()->json([
            'success' => true,
            'message' => count($toUpdateIds) . " soal berhasil diubah ke status '{$targetStatus}'." . ($skippedNeedsRevision > 0 ? " {$skippedNeedsRevision} soal berstatus 'needs_revision' dilewati agar direvisi terlebih dahulu." : ''),
            'data' => [
                'updated_count' => count($toUpdateIds),
                'skipped_needs_revision' => $skippedNeedsRevision,
                'target_status' => $targetStatus,
            ],
        ]);
    }

    /**
     * Non-destructive soft-delete archive so historical child attempts remain intact.
     */
    public function destroy(Request $request, int $id): JsonResponse
    {
        $question = AbilityBankQuestion::withTrashed()->findOrFail($id);

        if (! $question->trashed()) {
            $question->update([
                'review_status' => AbilityBankQuestion::STATUS_ARCHIVED,
                'is_active' => false,
                'reviewed_by' => $request->user()->id,
                'reviewed_at' => now(),
            ]);
            $question->delete();
        }

        AdminAuditLog::create([
            'actor_id' => $request->user()->id,
            'actor_name' => $request->user()->name,
            'action' => 'question_bank_archived',
            'entity_type' => 'ability_bank_question',
            'entity_id' => $question->id,
            'description' => "Mengarsipkan soal K{$question->grade_level}-#{$question->source_question_number} secara non-destruktif.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Soal berhasil diarsipkan (non-destruktif). Riwayat hasil anak tetap terjaga.',
        ]);
    }

    public function importCsv(Request $request): JsonResponse
    {
        $request->validate([
            'file' => ['required_without:csv_content', 'file', 'mimes:csv,txt', 'max:5120'],
            'csv_content' => ['required_without:file', 'string', 'max:2000000'],
            'file_name' => ['nullable', 'string', 'max:255'],
            'source_code' => ['nullable', 'string', 'max:80'],
            'update_existing' => ['nullable', 'boolean'],
            'strict_600' => ['nullable', 'boolean'],
            'dry_run' => ['nullable', 'boolean'],
        ]);

        $tempPath = null;
        try {
            if ($request->hasFile('file')) {
                $uploaded = $request->file('file');
                $path = $uploaded->getRealPath();
                $fileName = $uploaded->getClientOriginalName() ?: 'uploaded_question_bank.csv';
            } else {
                $tempPath = tempnam(sys_get_temp_dir(), 'mf_qbank_');
                if ($tempPath === false) {
                    return response()->json([
                        'success' => false,
                        'message' => 'Gagal membuat file sementara untuk impor CSV.',
                    ], 500);
                }
                file_put_contents($tempPath, (string) $request->input('csv_content'));
                $path = $tempPath;
                $fileName = (string) ($request->input('file_name') ?: 'pasted_question_bank.csv');
            }

            $result = $this->importer->importFromPath($path, [
                'source_code' => (string) ($request->input('source_code') ?: AbilityBankQuestion::DEFAULT_SOURCE_CODE),
                'file_name' => $fileName,
                'update_existing' => $request->boolean('update_existing', false),
                'strict_600' => $request->boolean('strict_600', false),
                'dry_run' => $request->boolean('dry_run', false),
                'actor' => $request->user(),
                'ip_address' => $request->ip(),
                'user_agent' => $request->userAgent(),
            ]);

            if (! $result['success']) {
                return response()->json([
                    'success' => false,
                    'message' => 'Validasi CSV gagal. Periksa daftar error sebelum mengimpor.',
                    'data' => $result['summary'],
                    'validation_report' => $result['validation_report'],
                ], 422);
            }

            $s = $result['summary'];
            $msg = $result['dry_run']
                ? "Pratinjau CSV valid: {$s['total_rows']} baris ({$s['inserted_count']} akan ditambah, {$s['updated_count']} diperbarui, {$s['skipped_count']} dilewati, {$s['needs_revision_count']} perlu perbaikan)."
                : "Impor CSV selesai: {$s['inserted_count']} soal baru, {$s['updated_count']} diperbarui, {$s['skipped_count']} dilewati ({$s['needs_revision_count']} ditandai needs_revision).";

            return response()->json([
                'success' => true,
                'message' => $msg,
                'data' => [
                    'dry_run' => $result['dry_run'],
                    'batch_id' => $result['batch']?->id,
                    'summary' => $s,
                    'validation_report' => $result['validation_report'],
                ],
            ]);
        } catch (Throwable $e) {
            return response()->json([
                'success' => false,
                'message' => $e->getMessage(),
            ], 422);
        } finally {
            if ($tempPath !== null && is_file($tempPath)) {
                @unlink($tempPath);
            }
        }
    }

    /**
     * @param  array<string, string>  $data
     */
    private function assertCaseSensitiveDistinctOptions(array $data): void
    {
        $opts = [
            trim((string) ($data['option_a'] ?? '')),
            trim((string) ($data['option_b'] ?? '')),
            trim((string) ($data['option_c'] ?? '')),
            trim((string) ($data['option_d'] ?? '')),
        ];

        if (count(array_unique($opts)) < 4) {
            throw ValidationException::withMessages([
                'option_a' => ['Keempat opsi jawaban (A, B, C, D) harus unik (perbedaan huruf besar/kecil diperbolehkan untuk soal ejaan/kapitalisasi).'],
            ]);
        }
    }

    private function buildSummary(mixed $gradeFilter, mixed $subjectFilter): array
    {
        $all = AbilityBankQuestion::withTrashed()
            ->select(['grade_level', 'subject', 'topic', 'difficulty', 'review_status', 'is_active', 'quality_flags', 'deleted_at'])
            ->get();

        $active = 0;
        $draft = 0;
        $needsRevision = 0;
        $archived = 0;
        $flaggedHard = 0;
        $flaggedInfo = 0;
        $matrix = [];
        $subjectsSet = array_keys(AbilityBankQuestion::SUBJECT_QUOTAS_PER_GRADE);

        for ($g = 1; $g <= 6; $g++) {
            $matrix[$g] = [
                'grade_level' => $g,
                'total' => 0,
                'active' => 0,
                'draft' => 0,
                'needs_revision' => 0,
                'subjects' => [],
            ];
        }

        $topics = [];
        foreach ($all as $q) {
            if (! in_array($q->subject, $subjectsSet, true)) {
                $subjectsSet[] = $q->subject;
            }

            if ($q->trashed() || $q->review_status === AbilityBankQuestion::STATUS_ARCHIVED) {
                $archived++;
                continue;
            }

            $g = (int) $q->grade_level;
            $s = $q->subject;

            if (! isset($matrix[$g]['subjects'][$s])) {
                $matrix[$g]['subjects'][$s] = [
                    'subject' => $s,
                    'total' => 0,
                    'active' => 0,
                    'draft' => 0,
                    'needs_revision' => 0,
                ];
            }

            $matrix[$g]['total']++;
            $matrix[$g]['subjects'][$s]['total']++;

            if ($q->review_status === AbilityBankQuestion::STATUS_ACTIVE && $q->is_active) {
                $active++;
                $matrix[$g]['active']++;
                $matrix[$g]['subjects'][$s]['active']++;
            } elseif ($q->review_status === AbilityBankQuestion::STATUS_NEEDS_REVISION) {
                $needsRevision++;
                $matrix[$g]['needs_revision']++;
                $matrix[$g]['subjects'][$s]['needs_revision']++;
            } else {
                $draft++;
                $matrix[$g]['draft']++;
                $matrix[$g]['subjects'][$s]['draft']++;
            }

            $flags = $q->quality_flags ?? [];
            if (count($flags) > 0) {
                $hasErr = collect($flags)->contains(fn ($f) => ($f['severity'] ?? '') === 'error');
                if ($hasErr) {
                    $flaggedHard++;
                } else {
                    $flaggedInfo++;
                }
            }

            $gradeMatch = ($gradeFilter === null || $gradeFilter === '' || (int) $gradeFilter === $g);
            $subjMatch = (! is_string($subjectFilter) || trim($subjectFilter) === '' || trim($subjectFilter) === $s);
            if ($gradeMatch && $subjMatch) {
                $topics[$q->topic] = true;
            }
        }

        $topicList = array_keys($topics);
        sort($topicList);

        $matrixRows = [];
        foreach ($matrix as $row) {
            $orderedSubjs = [];
            foreach ($subjectsSet as $sName) {
                if (isset($row['subjects'][$sName])) {
                    $orderedSubjs[] = $row['subjects'][$sName];
                }
            }
            $row['subjects'] = $orderedSubjs;
            $matrixRows[] = $row;
        }

        return [
            'total_non_archived' => $active + $draft + $needsRevision,
            'total_including_archived' => $all->count(),
            'active' => $active,
            'draft' => $draft,
            'needs_revision' => $needsRevision,
            'archived' => $archived,
            'flagged_hard' => $flaggedHard,
            'flagged_info' => $flaggedInfo,
            'available_subjects' => $subjectsSet,
            'available_topics' => $topicList,
            'available_difficulties' => AbilityBankQuestion::ALLOWED_DIFFICULTIES,
            'matrix_by_grade' => $matrixRows,
            'notice' => 'Soal impor awal berstatus draft / needs_revision (konten internal awal) sampai ditinjau dan disetujui Admin/Guru.',
        ];
    }
}
