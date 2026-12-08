<?php

namespace App\Services;

use App\Models\AbilityBankQuestion;
use App\Models\AdminAuditLog;
use App\Models\ChildProfile;
use App\Models\QuestionBankImportBatch;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use RuntimeException;

class QuestionBankCsvImportService
{
    public const EXPECTED_HEADERS = [
        'kelas',
        'nomor_soal',
        'mata_pelajaran',
        'topik',
        'tingkat_kesulitan',
        'pertanyaan',
        'opsi_A',
        'opsi_B',
        'opsi_C',
        'opsi_D',
        'kunci_jawaban',
        'pembahasan',
    ];

    /**
     * Validate and import an Ability Question Bank CSV file idempotently.
     *
     * @param  array{
     *   source_code?: string,
     *   file_name?: string,
     *   update_existing?: bool,
     *   strict_600?: bool,
     *   dry_run?: bool,
     *   actor?: ?User,
     *   ip_address?: ?string,
     *   user_agent?: ?string,
     * }  $options
     * @return array{
     *   success: bool,
     *   dry_run: bool,
     *   batch: ?QuestionBankImportBatch,
     *   summary: array<string, mixed>,
     *   validation_report: array<string, mixed>,
     * }
     */
    public function importFromPath(string $filePath, array $options = []): array
    {
        if (! is_file($filePath) || ! is_readable($filePath)) {
            throw new RuntimeException("File CSV tidak ditemukan atau tidak dapat dibaca: {$filePath}");
        }

        $rawBytes = file_get_contents($filePath);
        if ($rawBytes === false) {
            throw new RuntimeException("Gagal membaca isi file CSV: {$filePath}");
        }

        $fileSha256 = hash('sha256', $rawBytes);
        $hasBom = str_starts_with($rawBytes, "\xEF\xBB\xBF");
        $cleanBytes = $hasBom ? substr($rawBytes, 3) : $rawBytes;

        if (! mb_check_encoding($cleanBytes, 'UTF-8')) {
            throw new RuntimeException('Encoding file CSV tidak valid. Pastikan file menggunakan UTF-8.');
        }

        $sourceCode = trim((string) ($options['source_code'] ?? AbilityBankQuestion::DEFAULT_SOURCE_CODE));
        if ($sourceCode === '') {
            $sourceCode = AbilityBankQuestion::DEFAULT_SOURCE_CODE;
        }
        $sourceCode = substr($sourceCode, 0, 80);

        $fileName = (string) ($options['file_name'] ?? basename($filePath));
        $updateExisting = (bool) ($options['update_existing'] ?? false);
        $strict600 = (bool) ($options['strict_600'] ?? false);
        $dryRun = (bool) ($options['dry_run'] ?? false);
        /** @var ?User $actor */
        $actor = $options['actor'] ?? null;

        $parsed = $this->parseAndValidateCsv($cleanBytes, $hasBom, $strict600);
        $rows = $parsed['rows'];
        $report = $parsed['validation_report'];

        if (count($report['row_errors']) > 0) {
            return [
                'success' => false,
                'dry_run' => $dryRun,
                'batch' => null,
                'summary' => [
                    'source_code' => $sourceCode,
                    'file_name' => $fileName,
                    'file_sha256' => $fileSha256,
                    'total_rows' => $report['total_rows'],
                    'inserted_count' => 0,
                    'updated_count' => 0,
                    'skipped_count' => 0,
                    'flagged_count' => 0,
                    'needs_revision_count' => 0,
                    'draft_count' => 0,
                    'error_count' => count($report['row_errors']),
                ],
                'validation_report' => $report,
            ];
        }

        $flaggedRows = $this->annotateQualityFlags($rows, $sourceCode);
        $report['hard_flagged_items'] = $flaggedRows['hard_items'];
        $report['info_flagged_count'] = $flaggedRows['info_count'];
        $report['cross_grade_duplicate_groups'] = $flaggedRows['cross_grade_groups'];
        $report['case_only_option_questions'] = $flaggedRows['case_only_option_questions'];

        $rows = $flaggedRows['rows'];

        $needsRevisionCount = 0;
        $draftCount = 0;
        $anyFlaggedCount = 0;

        foreach ($rows as $row) {
            if ($row['has_hard_flags']) {
                $needsRevisionCount++;
            } else {
                $draftCount++;
            }
            if (count($row['quality_flags']) > 0) {
                $anyFlaggedCount++;
            }
        }

        if ($dryRun) {
            $preview = $this->previewIdempotency($rows, $sourceCode, $updateExisting);

            return [
                'success' => true,
                'dry_run' => true,
                'batch' => null,
                'summary' => [
                    'source_code' => $sourceCode,
                    'file_name' => $fileName,
                    'file_sha256' => $fileSha256,
                    'total_rows' => count($rows),
                    'inserted_count' => $preview['inserted'],
                    'updated_count' => $preview['updated'],
                    'skipped_count' => $preview['skipped'],
                    'flagged_count' => $anyFlaggedCount,
                    'needs_revision_count' => $needsRevisionCount,
                    'draft_count' => $draftCount,
                    'error_count' => 0,
                ],
                'validation_report' => $report,
            ];
        }

        $result = DB::transaction(function () use (
            $rows,
            $sourceCode,
            $fileName,
            $fileSha256,
            $updateExisting,
            $actor,
            $report,
            $anyFlaggedCount,
            $needsRevisionCount,
            $draftCount,
            $options
        ): array {
            $batch = QuestionBankImportBatch::create([
                'source_code' => $sourceCode,
                'file_name' => substr($fileName, 0, 255),
                'file_sha256' => $fileSha256,
                'total_rows' => count($rows),
                'inserted_count' => 0,
                'updated_count' => 0,
                'skipped_count' => 0,
                'flagged_count' => $needsRevisionCount,
                'error_count' => 0,
                'validation_report' => $report,
                'imported_by' => $actor?->id,
                'imported_at' => now(),
            ]);

            $existingMap = AbilityBankQuestion::withTrashed()
                ->where('source_code', $sourceCode)
                ->get()
                ->keyBy(fn (AbilityBankQuestion $q) => $q->grade_level . ':' . $q->source_question_number);

            $inserted = 0;
            $updated = 0;
            $skipped = 0;
            $archivedSkipped = 0;

            foreach ($rows as $row) {
                $lookupKey = $row['grade_level'] . ':' . $row['source_question_number'];
                /** @var ?AbilityBankQuestion $existing */
                $existing = $existingMap->get($lookupKey);

                $contentHash = AbilityBankQuestion::computeContentHash($row);

                if ($existing !== null) {
                    if (! $updateExisting) {
                        $skipped++;
                        continue;
                    }

                    if ($existing->trashed() || $existing->review_status === AbilityBankQuestion::STATUS_ARCHIVED) {
                        $skipped++;
                        $archivedSkipped++;
                        continue;
                    }

                    if ($existing->content_hash === $contentHash && ($existing->quality_flags ?? []) === $row['quality_flags']) {
                        $skipped++;
                        continue;
                    }

                    $nextStatus = $existing->review_status;
                    $nextActive = $existing->is_active;

                    if ($row['has_hard_flags']) {
                        $nextStatus = AbilityBankQuestion::STATUS_NEEDS_REVISION;
                        $nextActive = false;
                    }

                    $existing->update([
                        'import_batch_id' => $batch->id,
                        'grade_band' => ChildProfile::resolveGradeBand($row['grade_level']),
                        'subject' => $row['subject'],
                        'topic' => $row['topic'],
                        'difficulty' => $row['difficulty'],
                        'skill_domain' => AbilityBankQuestion::resolveSkillDomain($row['subject']),
                        'question_text' => $row['question_text'],
                        'option_a' => $row['option_a'],
                        'option_b' => $row['option_b'],
                        'option_c' => $row['option_c'],
                        'option_d' => $row['option_d'],
                        'correct_option' => $row['correct_option'],
                        'explanation' => $row['explanation'],
                        'is_enrichment' => AbilityBankQuestion::resolveIsEnrichment($row['grade_level'], $row['subject']),
                        'quality_flags' => count($row['quality_flags']) > 0 ? $row['quality_flags'] : null,
                        'review_status' => $nextStatus,
                        'is_active' => $nextActive,
                        'content_hash' => $contentHash,
                    ]);
                    $updated++;
                    continue;
                }

                $initialStatus = $row['has_hard_flags']
                    ? AbilityBankQuestion::STATUS_NEEDS_REVISION
                    : AbilityBankQuestion::STATUS_DRAFT;

                AbilityBankQuestion::create([
                    'import_batch_id' => $batch->id,
                    'source_code' => $sourceCode,
                    'grade_level' => $row['grade_level'],
                    'grade_band' => ChildProfile::resolveGradeBand($row['grade_level']),
                    'source_question_number' => $row['source_question_number'],
                    'subject' => $row['subject'],
                    'topic' => $row['topic'],
                    'difficulty' => $row['difficulty'],
                    'skill_domain' => AbilityBankQuestion::resolveSkillDomain($row['subject']),
                    'question_text' => $row['question_text'],
                    'option_a' => $row['option_a'],
                    'option_b' => $row['option_b'],
                    'option_c' => $row['option_c'],
                    'option_d' => $row['option_d'],
                    'correct_option' => $row['correct_option'],
                    'explanation' => $row['explanation'],
                    'review_status' => $initialStatus,
                    'is_active' => false, // Always awaits Admin/Guru review before Child Mode exposure
                    'is_enrichment' => AbilityBankQuestion::resolveIsEnrichment($row['grade_level'], $row['subject']),
                    'quality_flags' => count($row['quality_flags']) > 0 ? $row['quality_flags'] : null,
                    'review_notes' => $row['has_hard_flags']
                        ? 'Ditandai otomatis oleh validator impor CSV. Mohon tinjau & perbaiki sebelum diaktifkan.'
                        : null,
                    'content_hash' => $contentHash,
                ]);
                $inserted++;
            }

            if ($archivedSkipped > 0) {
                $report['warnings'][] = "{$archivedSkipped} soal berstatus arsip dilewati agar tidak aktif kembali tanpa persetujuan admin.";
            }

            $batch->update([
                'inserted_count' => $inserted,
                'updated_count' => $updated,
                'skipped_count' => $skipped,
                'flagged_count' => $needsRevisionCount,
                'validation_report' => $report,
            ]);

            if ($actor !== null) {
                AdminAuditLog::create([
                    'actor_id' => $actor->id,
                    'actor_name' => $actor->name,
                    'action' => 'question_bank_csv_imported',
                    'entity_type' => 'question_bank_import_batch',
                    'entity_id' => $batch->id,
                    'description' => "Impor CSV bank soal ({$fileName}): {$inserted} baru, {$updated} diperbarui, {$skipped} dilewati, {$needsRevisionCount} perlu perbaikan.",
                    'new_values' => [
                        'source_code' => $sourceCode,
                        'file_name' => $fileName,
                        'total_rows' => count($rows),
                        'inserted_count' => $inserted,
                        'updated_count' => $updated,
                        'skipped_count' => $skipped,
                        'needs_revision_count' => $needsRevisionCount,
                        'draft_count' => $draftCount,
                        'update_existing' => $updateExisting,
                    ],
                    'ip_address' => $options['ip_address'] ?? null,
                    'user_agent' => $options['user_agent'] ?? null,
                    'created_at' => now(),
                ]);
            }

            return [
                'batch' => $batch->fresh(),
                'summary' => [
                    'source_code' => $sourceCode,
                    'file_name' => $fileName,
                    'file_sha256' => $fileSha256,
                    'total_rows' => count($rows),
                    'inserted_count' => $inserted,
                    'updated_count' => $updated,
                    'skipped_count' => $skipped,
                    'flagged_count' => $anyFlaggedCount,
                    'needs_revision_count' => $needsRevisionCount,
                    'draft_count' => $draftCount,
                    'error_count' => 0,
                ],
                'validation_report' => $report,
            ];
        });

        return [
            'success' => true,
            'dry_run' => false,
            'batch' => $result['batch'],
            'summary' => $result['summary'],
            'validation_report' => $result['validation_report'],
        ];
    }

    /**
     * Parse raw UTF-8 (BOM already stripped) CSV bytes and validate structure.
     *
     * @return array{rows: array<int, array<string, mixed>>, validation_report: array<string, mixed>}
     */
    private function parseAndValidateCsv(string $cleanBytes, bool $hadBom, bool $strict600): array
    {
        $stream = fopen('php://temp', 'r+');
        if ($stream === false) {
            throw new RuntimeException('Gagal membuka stream memori sementara untuk CSV.');
        }

        fwrite($stream, $cleanBytes);
        rewind($stream);

        $header = fgetcsv($stream, 0, ',', '"', '\\');
        if ($header === false || $header === [null]) {
            fclose($stream);
            throw new RuntimeException('File CSV kosong atau tidak memiliki baris header.');
        }

        $normalizedHeader = array_map(
            fn ($col) => trim(ltrim((string) $col, "\xEF\xBB\xBF")),
            $header
        );

        $rowErrors = [];
        $warnings = [];

        if ($normalizedHeader !== self::EXPECTED_HEADERS) {
            fclose($stream);
            $expectedList = implode(', ', self::EXPECTED_HEADERS);
            $actualList = implode(', ', $normalizedHeader);
            throw new RuntimeException(
                "Header CSV tidak sesuai format wajib ({$expectedList}). Header ditemukan: {$actualList}"
            );
        }

        $rows = [];
        $seenKeys = [];
        $byGrade = [];
        $bySubject = [];
        $byGradeSubject = [];
        $byDifficulty = [];

        $lineNumber = 1;
        while (($record = fgetcsv($stream, 0, ',', '"', '\\')) !== false) {
            $lineNumber++;

            // Skip trailing blank lines cleanly
            if (count($record) === 1 && trim((string) ($record[0] ?? '')) === '') {
                continue;
            }

            if (count($record) !== count(self::EXPECTED_HEADERS)) {
                $rowErrors[] = [
                    'line' => $lineNumber,
                    'field' => 'columns',
                    'message' => 'Jumlah kolom harus 12, ditemukan ' . count($record) . '.',
                ];
                continue;
            }

            $assoc = array_combine(self::EXPECTED_HEADERS, array_map(fn ($v) => trim((string) $v), $record));

            $gradeRaw = $assoc['kelas'];
            if (! ctype_digit($gradeRaw) || (int) $gradeRaw < 1 || (int) $gradeRaw > 6) {
                $rowErrors[] = [
                    'line' => $lineNumber,
                    'field' => 'kelas',
                    'message' => "Nilai kelas harus angka 1–6 (ditemukan: '{$gradeRaw}').",
                ];
                continue;
            }
            $grade = (int) $gradeRaw;

            $numberRaw = $assoc['nomor_soal'];
            if (! ctype_digit($numberRaw) || (int) $numberRaw < 1) {
                $rowErrors[] = [
                    'line' => $lineNumber,
                    'field' => 'nomor_soal',
                    'message' => "Nomor soal harus bilangan bulat positif (ditemukan: '{$numberRaw}').",
                ];
                continue;
            }
            $questionNumber = (int) $numberRaw;

            $keyPair = "{$grade}:{$questionNumber}";
            if (isset($seenKeys[$keyPair])) {
                $rowErrors[] = [
                    'line' => $lineNumber,
                    'field' => 'nomor_soal',
                    'message' => "Duplikat nomor_soal {$questionNumber} untuk Kelas {$grade} (sudah muncul di baris {$seenKeys[$keyPair]}).",
                ];
                continue;
            }
            $seenKeys[$keyPair] = $lineNumber;

            $requiredFields = [
                'mata_pelajaran',
                'topik',
                'tingkat_kesulitan',
                'pertanyaan',
                'opsi_A',
                'opsi_B',
                'opsi_C',
                'opsi_D',
                'kunci_jawaban',
                'pembahasan',
            ];
            $missing = [];
            foreach ($requiredFields as $field) {
                if ($assoc[$field] === '') {
                    $missing[] = $field;
                }
            }
            if (count($missing) > 0) {
                $rowErrors[] = [
                    'line' => $lineNumber,
                    'field' => implode(',', $missing),
                    'message' => 'Kolom wajib kosong: ' . implode(', ', $missing) . '.',
                ];
                continue;
            }

            $difficulty = $this->normalizeDifficulty($assoc['tingkat_kesulitan']);
            if ($difficulty === null) {
                $rowErrors[] = [
                    'line' => $lineNumber,
                    'field' => 'tingkat_kesulitan',
                    'message' => "Tingkat kesulitan tidak valid: '{$assoc['tingkat_kesulitan']}'. Gunakan Mudah, Menengah, atau Menantang.",
                ];
                continue;
            }

            $correctOption = strtoupper($assoc['kunci_jawaban']);
            if (! in_array($correctOption, AbilityBankQuestion::ALLOWED_OPTIONS, true)) {
                $rowErrors[] = [
                    'line' => $lineNumber,
                    'field' => 'kunci_jawaban',
                    'message' => "Kunci jawaban harus A, B, C, atau D (ditemukan: '{$assoc['kunci_jawaban']}').",
                ];
                continue;
            }

            $subject = $assoc['mata_pelajaran'];

            $byGrade[$grade] = ($byGrade[$grade] ?? 0) + 1;
            $bySubject[$subject] = ($bySubject[$subject] ?? 0) + 1;
            $byGradeSubject[$grade][$subject] = ($byGradeSubject[$grade][$subject] ?? 0) + 1;
            $byDifficulty[$difficulty] = ($byDifficulty[$difficulty] ?? 0) + 1;

            $rows[] = [
                'line' => $lineNumber,
                'grade_level' => $grade,
                'source_question_number' => $questionNumber,
                'subject' => $subject,
                'topic' => $assoc['topik'],
                'difficulty' => $difficulty,
                'question_text' => $assoc['pertanyaan'],
                'option_a' => $assoc['opsi_A'],
                'option_b' => $assoc['opsi_B'],
                'option_c' => $assoc['opsi_C'],
                'option_d' => $assoc['opsi_D'],
                'correct_option' => $correctOption,
                'explanation' => $assoc['pembahasan'],
                'quality_flags' => [],
                'has_hard_flags' => false,
            ];
        }

        fclose($stream);

        if (count($rows) === 0 && count($rowErrors) === 0) {
            $rowErrors[] = [
                'line' => 1,
                'field' => 'file',
                'message' => 'Tidak ada baris soal pada file CSV.',
            ];
        }

        ksort($byGrade);
        ksort($byGradeSubject);

        $blueprintWarnings = [];
        if (count($rows) !== 600) {
            $blueprintWarnings[] = 'Jumlah soal pada CSV adalah ' . count($rows) . ' (blueprint penuh RuangTumbuh: 600 soal).';
        }
        for ($g = 1; $g <= 6; $g++) {
            $gradeTotal = $byGrade[$g] ?? 0;
            if ($gradeTotal !== 100) {
                $blueprintWarnings[] = "Kelas {$g} memiliki {$gradeTotal} soal (target blueprint penuh: 100 soal).";
            }
            foreach (AbilityBankQuestion::SUBJECT_QUOTAS_PER_GRADE as $subj => $quota) {
                $actual = $byGradeSubject[$g][$subj] ?? 0;
                if ($actual !== $quota) {
                    $blueprintWarnings[] = "Kelas {$g} - {$subj}: {$actual} soal (target blueprint penuh: {$quota}).";
                }
            }
        }

        if ($strict600 && count($blueprintWarnings) > 0) {
            foreach ($blueprintWarnings as $bw) {
                $rowErrors[] = [
                    'line' => 0,
                    'field' => 'blueprint',
                    'message' => $bw,
                ];
            }
        } elseif (count($blueprintWarnings) > 0) {
            $warnings = array_merge($warnings, array_slice($blueprintWarnings, 0, 12));
        }

        return [
            'rows' => $rows,
            'validation_report' => [
                'had_utf8_bom' => $hadBom,
                'total_rows' => count($rows),
                'meets_600_blueprint' => count($blueprintWarnings) === 0,
                'distribution_by_grade' => $byGrade,
                'distribution_by_subject' => $bySubject,
                'distribution_by_grade_subject' => $byGradeSubject,
                'distribution_by_difficulty' => $byDifficulty,
                'warnings' => $warnings,
                'row_errors' => array_slice($rowErrors, 0, 100),
                'total_error_count' => count($rowErrors),
            ],
        ];
    }

    /**
     * Programmatically detect ambiguous/defective questions (hard flags -> needs_revision)
     * and informational notes (soft flags -> remains draft, never auto-deleted).
     *
     * @param  array<int, array<string, mixed>>  $rows
     * @return array{
     *   rows: array<int, array<string, mixed>>,
     *   hard_items: array<int, array<string, mixed>>,
     *   info_count: int,
     *   cross_grade_groups: int,
     *   case_only_option_questions: array<int, string>,
     * }
     */
    private function annotateQualityFlags(array $rows, string $sourceCode): array
    {
        $sameGradePromptFirst = [];
        $allPromptOccurrences = [];
        $caseOnlyOptionQuestions = [];

        // Index normalized prompts inside incoming batch
        foreach ($rows as $idx => $row) {
            $code = sprintf('K%d-#%d', $row['grade_level'], $row['source_question_number']);
            $stripped = $this->normalizePrompt($row['question_text'], stripVariantTag: true);
            $exactNorm = $this->normalizePrompt($row['question_text'], stripVariantTag: false);

            $sameGradeKey = $row['grade_level'] . '|' . $stripped;
            if (! isset($sameGradePromptFirst[$sameGradeKey])) {
                $sameGradePromptFirst[$sameGradeKey] = [
                    'index' => $idx,
                    'code' => $code,
                ];
            }

            $allPromptOccurrences[$exactNorm][] = [
                'index' => $idx,
                'grade_level' => $row['grade_level'],
                'code' => $code,
                'options_sig' => $this->optionsSignature($row),
            ];
        }

        // Also inspect existing DB questions of the same source for partial CSV uploads
        $existingQuestions = AbilityBankQuestion::query()
            ->select(['grade_level', 'source_question_number', 'question_text', 'option_a', 'option_b', 'option_c', 'option_d'])
            ->where('source_code', $sourceCode)
            ->get();

        $batchKeySet = [];
        foreach ($rows as $row) {
            $batchKeySet[$row['grade_level'] . ':' . $row['source_question_number']] = true;
        }

        foreach ($existingQuestions as $eq) {
            $k = $eq->grade_level . ':' . $eq->source_question_number;
            if (isset($batchKeySet[$k])) {
                continue;
            }
            $exactNorm = $this->normalizePrompt($eq->question_text, stripVariantTag: false);
            $allPromptOccurrences[$exactNorm][] = [
                'index' => null,
                'grade_level' => $eq->grade_level,
                'code' => sprintf('K%d-#%d', $eq->grade_level, $eq->source_question_number),
                'options_sig' => $this->optionsSignature([
                    'option_a' => $eq->option_a,
                    'option_b' => $eq->option_b,
                    'option_c' => $eq->option_c,
                    'option_d' => $eq->option_d,
                ]),
            ];
        }

        $crossGradeGroupKeys = [];
        $hardItems = [];
        $infoCount = 0;

        foreach ($rows as $idx => $row) {
            $flags = [];
            $code = sprintf('K%d-#%d', $row['grade_level'], $row['source_question_number']);
            $options = [
                'A' => $row['option_a'],
                'B' => $row['option_b'],
                'C' => $row['option_c'],
                'D' => $row['option_d'],
            ];

            // 1. Case-sensitive duplicate option check (preserves valid capitalization questions K1-#40, K2-#30!)
            if (count(array_unique(array_values($options))) < 4) {
                $flags[] = [
                    'code' => 'duplicate_option_exact',
                    'severity' => 'error',
                    'message' => 'Terdapat opsi jawaban yang sama persis (case-sensitive).',
                ];
            } else {
                $lowerOptions = array_map(fn ($v) => mb_strtolower($v, 'UTF-8'), array_values($options));
                if (count(array_unique($lowerOptions)) < 4) {
                    $caseOnlyOptionQuestions[] = $code;
                }
            }

            // 2. Tied maximum / minimum data ambiguity (e.g. K1-#18: 4 jeruk & 4 pisang; K1-#99: 6 cerita & 6 komik)
            $tiedNote = $this->detectTiedExtremumData($row['question_text']);
            if ($tiedNote !== null) {
                $flags[] = [
                    'code' => 'tied_extremum_data',
                    'severity' => 'error',
                    'message' => $tiedNote,
                ];
            }

            // 3. Raw "(varian N)" label or exact same-grade duplicate prompt (e.g. K2-#12 duplicate of K2-#9)
            $stripped = $this->normalizePrompt($row['question_text'], stripVariantTag: true);
            $sameGradeKey = $row['grade_level'] . '|' . $stripped;
            $hasVariantTag = preg_match('/\(\s*varian\s*\d+\s*\)/iu', $row['question_text']) === 1;
            $firstInGrade = $sameGradePromptFirst[$sameGradeKey] ?? null;

            if ($hasVariantTag || ($firstInGrade !== null && $firstInGrade['index'] !== $idx)) {
                $refCode = ($firstInGrade !== null && $firstInGrade['index'] !== $idx)
                    ? $firstInGrade['code']
                    : null;
                $flags[] = [
                    'code' => 'same_grade_duplicate_or_variant',
                    'severity' => 'error',
                    'message' => $refCode
                        ? "Duplikat/varian mentah di kelas yang sama (mirip {$refCode}). Mohon revisi agar tidak membingungkan siswa."
                        : 'Pertanyaan mengandung label "(varian N)" mentah. Mohon bersihkan teks pertanyaan.',
                ];
            }

            // 4. Correct answer literally leaked inside parenthetical hint (e.g. K3-#66 "(older)")
            $correctText = trim($options[$row['correct_option']] ?? '');
            if ($this->detectLeakedAnswerInParentheses($row['question_text'], $correctText)) {
                $flags[] = [
                    'code' => 'answer_leaked_in_prompt',
                    'severity' => 'error',
                    'message' => "Teks jawaban benar ('{$correctText}') muncul langsung di dalam tanda kurung pada pertanyaan.",
                ];
            }

            // 5. "kelipatan 1" ambiguity when multiple numeric options exist (e.g. K4-#18)
            if ($this->detectMultipleOfOneAmbiguity($row['question_text'], array_values($options))) {
                $flags[] = [
                    'code' => 'multiple_of_one_ambiguity',
                    'severity' => 'error',
                    'message' => 'Pertanyaan "kelipatan 1" ambigu karena beberapa opsi bilangan bulat semuanya merupakan kelipatan 1.',
                ];
            }

            // 6. Cross-grade duplicate prompt (informational ONLY — kept as draft, never auto-deleted)
            $exactNorm = $this->normalizePrompt($row['question_text'], stripVariantTag: false);
            $occurrences = $allPromptOccurrences[$exactNorm] ?? [];
            $otherGrades = array_values(array_filter(
                $occurrences,
                fn (array $occ) => $occ['grade_level'] !== $row['grade_level']
            ));

            if (count($otherGrades) > 0) {
                $crossGradeGroupKeys[$exactNorm] = true;
                $myOptSig = $this->optionsSignature($row);
                $sameOptionsPeers = array_values(array_filter(
                    $otherGrades,
                    fn (array $occ) => $occ['options_sig'] === $myOptSig
                ));
                $peerCodes = array_map(fn (array $occ) => $occ['code'], $otherGrades);

                if (count($sameOptionsPeers) > 0) {
                    $flags[] = [
                        'code' => 'cross_grade_duplicate_prompt',
                        'severity' => 'info',
                        'message' => 'Teks soal & opsi identik dengan kelas lain (' . implode(', ', array_slice($peerCodes, 0, 5)) . '). Tidak dihapus otomatis; tetap terpisah per kelas.',
                    ];
                } else {
                    $flags[] = [
                        'code' => 'cross_grade_shared_instruction',
                        'severity' => 'info',
                        'message' => 'Instruksi soal sama dengan kelas lain (' . implode(', ', array_slice($peerCodes, 0, 5)) . '), namun opsi jawaban berbeda.',
                    ];
                }
            }

            $hasHard = false;
            $hasInfo = false;
            foreach ($flags as $flag) {
                if ($flag['severity'] === 'error') {
                    $hasHard = true;
                } else {
                    $hasInfo = true;
                }
            }

            if ($hasHard) {
                $hardItems[] = [
                    'code' => $code,
                    'grade_level' => $row['grade_level'],
                    'source_question_number' => $row['source_question_number'],
                    'subject' => $row['subject'],
                    'topic' => $row['topic'],
                    'flags' => array_values(array_filter($flags, fn ($f) => $f['severity'] === 'error')),
                ];
            }
            if ($hasInfo && ! $hasHard) {
                $infoCount++;
            }

            $rows[$idx]['quality_flags'] = $flags;
            $rows[$idx]['has_hard_flags'] = $hasHard;
        }

        return [
            'rows' => $rows,
            'hard_items' => $hardItems,
            'info_count' => $infoCount,
            'cross_grade_groups' => count($crossGradeGroupKeys),
            'case_only_option_questions' => array_values(array_unique($caseOnlyOptionQuestions)),
        ];
    }

    /**
     * Detect inline count lists where two or more items share the highest/lowest value
     * when the question asks for "paling banyak" / "paling sedikit".
     */
    private function detectTiedExtremumData(string $questionText): ?string
    {
        $asksMax = preg_match('/\b(paling\s+banyak|terbanyak)\b/iu', $questionText) === 1;
        $asksMin = preg_match('/\b(paling\s+sedikit|tersedikit)\b/iu', $questionText) === 1;

        if (! $asksMax && ! $asksMin) {
            return null;
        }

        // Ignore prompts that explicitly ask "ada berapa" / "selisih" / "jumlah"
        if (preg_match('/\b(selisih|jumlahnya\s+berapa|sama\s+banyak)\b/iu', $questionText) === 1) {
            return null;
        }

        $firstSentence = explode('.', $questionText)[0] ?? $questionText;
        if (! preg_match_all('/\b(\d+)\s+([a-zA-ZÀ-ÿ]+(?:\s+[a-zA-ZÀ-ÿ]+)?)/u', $firstSentence, $matches, PREG_SET_ORDER)) {
            return null;
        }

        if (count($matches) < 2) {
            return null;
        }

        $counts = [];
        foreach ($matches as $m) {
            $val = (int) $m[1];
            $label = trim($m[2]);
            // Skip sentence connectors mistakenly captured or time/grade references
            if (preg_match('/^(kelas|hari|minggu|bulan|tahun|cm|kg|m|km|orang\s+memilih)$/iu', $label)) {
                continue;
            }
            $counts[] = ['value' => $val, 'label' => $label];
        }

        if (count($counts) < 2) {
            return null;
        }

        $values = array_column($counts, 'value');
        if ($asksMax) {
            $max = max($values);
            $tied = array_values(array_filter($counts, fn ($c) => $c['value'] === $max));
            if (count($tied) >= 2) {
                $labels = implode(' & ', array_map(fn ($c) => "{$c['value']} {$c['label']}", $tied));

                return "Nilai maksimum seri ({$labels}) pada pertanyaan 'paling banyak' sehingga kunci jawaban ambigu.";
            }
        }

        if ($asksMin) {
            $min = min($values);
            $tied = array_values(array_filter($counts, fn ($c) => $c['value'] === $min));
            if (count($tied) >= 2) {
                $labels = implode(' & ', array_map(fn ($c) => "{$c['value']} {$c['label']}", $tied));

                return "Nilai minimum seri ({$labels}) pada pertanyaan 'paling sedikit' sehingga kunci jawaban ambigu.";
            }
        }

        return null;
    }

    /**
     * Detect exact correct answer text appearing inside a parenthetical hint in a fill-in-the-blank prompt.
     */
    private function detectLeakedAnswerInParentheses(string $questionText, string $correctText): bool
    {
        if ($correctText === '' || mb_strlen($correctText, 'UTF-8') < 2) {
            return false;
        }

        // Only inspect fill-in-the-blank / completion style prompts containing dots/underscores
        if (! str_contains($questionText, '...') && ! str_contains($questionText, '___')) {
            return false;
        }

        if (! preg_match_all('/\(\s*([^()]+?)\s*\)/u', $questionText, $matches)) {
            return false;
        }

        $normalizedAnswer = mb_strtolower(trim($correctText), 'UTF-8');
        foreach ($matches[1] as $inside) {
            $normalizedInside = mb_strtolower(trim($inside), 'UTF-8');
            if ($normalizedInside === $normalizedAnswer) {
                return true;
            }
        }

        return false;
    }

    /**
     * Detect "kelipatan 1" ambiguity when at least two answer choices are integers.
     *
     * @param  array<int, string>  $options
     */
    private function detectMultipleOfOneAmbiguity(string $questionText, array $options): bool
    {
        if (preg_match('/\bkelipatan\s+1\b(?!\d)/iu', $questionText) !== 1) {
            return false;
        }

        $integerOptions = 0;
        foreach ($options as $opt) {
            if (preg_match('/^\d+$/', trim($opt)) === 1 && (int) trim($opt) >= 1) {
                $integerOptions++;
            }
        }

        return $integerOptions >= 2;
    }

    private function normalizeDifficulty(string $raw): ?string
    {
        $map = [
            'mudah' => AbilityBankQuestion::DIFFICULTY_EASY,
            'menengah' => AbilityBankQuestion::DIFFICULTY_MEDIUM,
            'sedang' => AbilityBankQuestion::DIFFICULTY_MEDIUM,
            'menantang' => AbilityBankQuestion::DIFFICULTY_CHALLENGING,
            'sulit' => AbilityBankQuestion::DIFFICULTY_CHALLENGING,
        ];

        $key = mb_strtolower(trim($raw), 'UTF-8');

        return $map[$key] ?? null;
    }

    private function normalizePrompt(string $text, bool $stripVariantTag): string
    {
        $clean = $text;
        if ($stripVariantTag) {
            $clean = (string) preg_replace('/\(\s*varian\s*\d+\s*\)/iu', '', $clean);
        }
        $clean = (string) preg_replace('/\s+/u', ' ', trim($clean));

        return mb_strtolower($clean, 'UTF-8');
    }

    private function optionsSignature(array $row): string
    {
        return md5(implode('||', [
            trim((string) ($row['option_a'] ?? '')),
            trim((string) ($row['option_b'] ?? '')),
            trim((string) ($row['option_c'] ?? '')),
            trim((string) ($row['option_d'] ?? '')),
        ]));
    }

    /**
     * @param  array<int, array<string, mixed>>  $rows
     * @return array{inserted: int, updated: int, skipped: int}
     */
    private function previewIdempotency(array $rows, string $sourceCode, bool $updateExisting): array
    {
        $existingMap = AbilityBankQuestion::withTrashed()
            ->where('source_code', $sourceCode)
            ->get()
            ->keyBy(fn (AbilityBankQuestion $q) => $q->grade_level . ':' . $q->source_question_number);

        $inserted = 0;
        $updated = 0;
        $skipped = 0;

        foreach ($rows as $row) {
            $lookupKey = $row['grade_level'] . ':' . $row['source_question_number'];
            /** @var ?AbilityBankQuestion $existing */
            $existing = $existingMap->get($lookupKey);

            if ($existing === null) {
                $inserted++;
                continue;
            }

            if (! $updateExisting || $existing->trashed() || $existing->review_status === AbilityBankQuestion::STATUS_ARCHIVED) {
                $skipped++;
                continue;
            }

            $contentHash = AbilityBankQuestion::computeContentHash($row);
            if ($existing->content_hash === $contentHash && ($existing->quality_flags ?? []) === $row['quality_flags']) {
                $skipped++;
            } else {
                $updated++;
            }
        }

        return [
            'inserted' => $inserted,
            'updated' => $updated,
            'skipped' => $skipped,
        ];
    }
}
