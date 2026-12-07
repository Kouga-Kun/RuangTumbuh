<?php

namespace Tests\Feature;

use App\Models\AbilityBankQuestion;
use App\Models\AbilityBankSession;
use App\Models\AdminAuditLog;
use App\Models\ChildActivityLog;
use App\Models\ChildProfile;
use App\Models\QuestionBankImportBatch;
use App\Models\User;
use App\Services\QuestionBankCsvImportService;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Tests\TestCase;

class AbilityQuestionBankTest extends TestCase
{
    use RefreshDatabase;

    private string $csvPath;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
        $this->csvPath = database_path('data/majorfit_bank_soal_600_soal.csv');
    }

    private function importFull600Csv(): array
    {
        $service = app(QuestionBankCsvImportService::class);

        return $service->importFromPath($this->csvPath, [
            'source_code' => AbilityBankQuestion::DEFAULT_SOURCE_CODE,
            'file_name' => 'majorfit_bank_soal_600_soal.csv',
            'strict_600' => true,
        ]);
    }

    private function activateCleanDrafts(?int $gradeLevel = null, ?string $subject = null): int
    {
        $query = AbilityBankQuestion::query()
            ->where('review_status', AbilityBankQuestion::STATUS_DRAFT);

        if ($gradeLevel !== null) {
            $query->where('grade_level', $gradeLevel);
        }
        if ($subject !== null) {
            $query->where('subject', $subject);
        }

        return $query->update([
            'review_status' => AbilityBankQuestion::STATUS_ACTIVE,
            'is_active' => true,
            'reviewed_at' => now(),
        ]);
    }

    private function assertArrayDoesNotContainKeysRecursive(array $payload, array $forbiddenKeys, string $path = 'root'): void
    {
        foreach ($payload as $key => $value) {
            $currentPath = $path . '.' . $key;
            if (is_string($key) && in_array($key, $forbiddenKeys, true)) {
                $this->fail("Kunci terlarang '{$key}' bocor di payload pada path {$currentPath}!");
            }
            if (is_array($value)) {
                $this->assertArrayDoesNotContainKeysRecursive($value, $forbiddenKeys, $currentPath);
            }
        }
    }

    public function test_csv_import_validates_600_rows_flags_exact_5_defects_and_is_idempotent(): void
    {
        $this->assertFileExists($this->csvPath);

        $first = $this->importFull600Csv();
        $this->assertTrue($first['success']);
        $this->assertSame(600, $first['summary']['total_rows']);
        $this->assertSame(600, $first['summary']['inserted_count']);
        $this->assertSame(0, $first['summary']['skipped_count']);
        $this->assertSame(595, $first['summary']['draft_count']);
        $this->assertSame(5, $first['summary']['needs_revision_count']);
        $this->assertTrue($first['validation_report']['meets_600_blueprint']);
        $this->assertSame(20, $first['validation_report']['cross_grade_duplicate_groups']);

        // Exact database totals & initial unvalidated status
        $this->assertSame(600, AbilityBankQuestion::count());
        $this->assertSame(0, AbilityBankQuestion::where('is_active', true)->count());
        $this->assertSame(595, AbilityBankQuestion::where('review_status', 'draft')->count());
        $this->assertSame(5, AbilityBankQuestion::where('review_status', 'needs_revision')->count());
        $this->assertSame(60, AbilityBankQuestion::where('is_enrichment', true)->count());

        // 100 per grade & exact subject quotas per grade
        for ($g = 1; $g <= 6; $g++) {
            $this->assertSame(100, AbilityBankQuestion::where('grade_level', $g)->count(), "Kelas {$g} harus 100 soal.");
            foreach (AbilityBankQuestion::SUBJECT_QUOTAS_PER_GRADE as $subj => $quota) {
                $this->assertSame(
                    $quota,
                    AbilityBankQuestion::where('grade_level', $g)->where('subject', $subj)->count(),
                    "Kelas {$g} - {$subj} harus {$quota} soal."
                );
            }
        }

        // Exact 5 content defects flagged as needs_revision (not deleted!)
        $flaggedCodes = AbilityBankQuestion::where('review_status', 'needs_revision')
            ->orderBy('grade_level')
            ->orderBy('source_question_number')
            ->get()
            ->map(fn (AbilityBankQuestion $q) => "K{$q->grade_level}-#{$q->source_question_number}")
            ->all();

        $this->assertSame(['K1-#18', 'K1-#99', 'K2-#12', 'K3-#66', 'K4-#18'], $flaggedCodes);

        // Valid case-sensitive capitalization questions MUST stay clean draft (not flagged as error!)
        $k1q40 = AbilityBankQuestion::where('grade_level', 1)->where('source_question_number', 40)->firstOrFail();
        $k2q30 = AbilityBankQuestion::where('grade_level', 2)->where('source_question_number', 30)->firstOrFail();
        $this->assertSame('draft', $k1q40->review_status);
        $this->assertSame('draft', $k2q30->review_status);

        // Admin edit must be preserved on default re-import
        $k1q1 = AbilityBankQuestion::where('grade_level', 1)->where('source_question_number', 1)->firstOrFail();
        $k1q1->update(['review_notes' => 'Catatan review guru kelas 1']);

        // Second import (idempotency check)
        $second = $this->importFull600Csv();
        $this->assertTrue($second['success']);
        $this->assertSame(0, $second['summary']['inserted_count']);
        $this->assertSame(0, $second['summary']['updated_count']);
        $this->assertSame(600, $second['summary']['skipped_count']);
        $this->assertSame(600, AbilityBankQuestion::count());
        $this->assertSame(2, QuestionBankImportBatch::count());
        $this->assertSame('Catatan review guru kelas 1', $k1q1->fresh()->review_notes);

        // Malformed CSV must fail validation without inserting partial rows
        $badCsv = tempnam(sys_get_temp_dir(), 'bad_qbank_');
        file_put_contents(
            $badCsv,
            "kelas,nomor_soal,mata_pelajaran,topik,tingkat_kesulitan,pertanyaan,opsi_A,opsi_B,opsi_C,opsi_D,kunci_jawaban,pembahasan\n" .
            "7,1,Matematika,Bilangan,Mudah,Berapa 1+1?,1,2,3,4,E,Dua.\n"
        );
        try {
            $badResult = app(QuestionBankCsvImportService::class)->importFromPath($badCsv, [
                'source_code' => 'BAD_TEST_SRC',
            ]);
            $this->assertFalse($badResult['success']);
            $this->assertGreaterThan(0, $badResult['summary']['error_count']);
            $this->assertSame(0, AbilityBankQuestion::where('source_code', 'BAD_TEST_SRC')->count());
        } finally {
            @unlink($badCsv);
        }
    }

    public function test_draft_and_needs_revision_questions_are_blocked_until_admin_approves(): void
    {
        $this->importFull600Csv();

        $parent = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $admin = User::where('email', 'admin@majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $parent->id)->where('grade_level', 2)->firstOrFail();

        // Initially 0 active, 99 draft, 1 needs_revision (K2-#12)
        $overview = $this->actingAs($parent, 'sanctum')
            ->getJson("/api/v1/children/{$rafi->id}/question-bank/overview")
            ->assertOk()
            ->json('data');

        $this->assertSame(0, $overview['pool']['active_count']);
        $this->assertSame(99, $overview['pool']['draft_count']);
        $this->assertSame(1, $overview['pool']['needs_revision_count']);
        $this->assertFalse($overview['pool']['can_start']);

        // Starting a session fails clearly with 422
        $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/question-bank/sessions", ['question_count' => 10])
            ->assertStatus(422)
            ->assertJsonPath('errors.error_code.0', 'insufficient_active_questions');

        // Admin bulk-activates all clean drafts (with needs_revision protected!)
        $bulkRes = $this->actingAs($admin, 'sanctum')
            ->postJson('/api/v1/admin/question-bank/bulk-status', [
                'target_status' => 'active',
                'source_status' => 'all',
                'include_needs_revision' => false,
                'review_notes' => 'Disetujui batch QA awal',
            ])
            ->assertOk()
            ->json('data');

        $this->assertSame(595, $bulkRes['updated_count']);
        $this->assertSame(5, $bulkRes['skipped_needs_revision']);
        $this->assertSame(5, AbilityBankQuestion::where('review_status', 'needs_revision')->where('is_active', false)->count());

        // Now Rafi can start!
        $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/question-bank/sessions", ['question_count' => 10])
            ->assertCreated()
            ->assertJsonPath('data.session.grade_level', 2)
            ->assertJsonPath('data.session.question_count', 10);
    }

    public function test_exact_grade_isolation_custom_distribution_and_zero_duplicates_across_all_6_grades(): void
    {
        $this->importFull600Csv();
        $this->activateCleanDrafts();

        $parent = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();

        for ($grade = 1; $grade <= 6; $grade++) {
            $child = ChildProfile::where('parent_user_id', $parent->id)
                ->where('grade_level', $grade)
                ->first();

            if (! $child) {
                $child = ChildProfile::create([
                    'parent_user_id' => $parent->id,
                    'nickname' => "SiswaK{$grade}",
                    'full_name' => "Siswa Kelas {$grade}",
                    'grade_level' => $grade,
                    'grade_band' => ChildProfile::resolveGradeBand($grade),
                    'avatar_code' => 'star',
                    'theme_color' => 'teal',
                    'is_active' => true,
                ]);
            }

            $session = $this->actingAs($parent, 'sanctum')
                ->postJson("/api/v1/children/{$child->id}/question-bank/sessions", [
                    'question_count' => 12,
                    'force_new' => true,
                ])
                ->assertCreated()
                ->json('data.session');

            $questions = $session['questions'];
            $this->assertCount(12, $questions);

            $ids = [];
            $subjectsSeen = [];
            foreach ($questions as $q) {
                $this->assertSame($grade, $q['grade_level'], "Soal kelas lain bocor ke Kelas {$grade}!");
                $ids[] = $q['question_id'];
                $subjectsSeen[$q['subject']] = ($subjectsSeen[$q['subject']] ?? 0) + 1;
            }

            $this->assertCount(12, array_unique($ids), "Ada soal duplikat dalam satu sesi Kelas {$grade}!");
            // Mixed 12-question session across 6 subjects should cover all 6 subjects evenly (2 each)
            $this->assertCount(6, $subjectsSeen, "Sesi campuran 12 soal Kelas {$grade} harus merata 6 mapel.");
        }

        // Verify custom subject_distribution (4 Mat + 3 B.Indo + 3 IPAS = 10)
        $dafa = ChildProfile::where('parent_user_id', $parent->id)->where('grade_level', 6)->firstOrFail();
        $custom = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$dafa->id}/question-bank/sessions", [
                'force_new' => true,
                'subject_distribution' => [
                    'Matematika' => 4,
                    'Bahasa Indonesia' => 3,
                    'IPAS' => 3,
                ],
            ])
            ->assertCreated()
            ->json('data.session');

        $counts = collect($custom['questions'])->countBy('subject')->all();
        $this->assertSame(4, $counts['Matematika'] ?? 0);
        $this->assertSame(3, $counts['Bahasa Indonesia'] ?? 0);
        $this->assertSame(3, $counts['IPAS'] ?? 0);
    }

    public function test_anti_repeat_prioritizes_unseen_questions_and_supports_allow_repeat(): void
    {
        $this->importFull600Csv();

        // Activate EXACTLY 15 Matematika questions for Kelas 6
        $idsToActivate = AbilityBankQuestion::where('grade_level', 6)
            ->where('subject', 'Matematika')
            ->where('review_status', 'draft')
            ->orderBy('source_question_number')
            ->limit(15)
            ->pluck('id');

        AbilityBankQuestion::whereIn('id', $idsToActivate)->update([
            'review_status' => 'active',
            'is_active' => true,
        ]);

        $parent = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $dafa = ChildProfile::where('parent_user_id', $parent->id)->where('grade_level', 6)->firstOrFail();

        // Session 1: take 10 fresh questions & complete
        $s1 = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$dafa->id}/question-bank/sessions", [
                'subject' => 'Matematika',
                'question_count' => 10,
            ])
            ->assertCreated()
            ->json('data.session');

        $s1Ids = array_column($s1['questions'], 'question_id');
        $this->assertCount(10, array_unique($s1Ids));

        $this->actingAs($parent, 'sanctum')
            ->putJson("/api/v1/children/{$dafa->id}/question-bank/sessions/{$s1['id']}/answers", [
                'answers' => array_map(fn ($id) => ['question_id' => $id, 'selected_option' => 'A'], $s1Ids),
            ])
            ->assertOk();

        $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$dafa->id}/question-bank/sessions/{$s1['id']}/submit")
            ->assertOk();

        // Requesting 10 fresh when only 5 remain -> 422 fresh_questions_exhausted
        $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$dafa->id}/question-bank/sessions", [
                'subject' => 'Matematika',
                'question_count' => 10,
                'allow_repeat' => false,
            ])
            ->assertStatus(422)
            ->assertJsonPath('errors.error_code.0', 'fresh_questions_exhausted')
            ->assertJsonPath('errors.fresh_count.0', 5);

        // Session 2: requesting 5 fresh -> ZERO overlap with Session 1!
        $s2 = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$dafa->id}/question-bank/sessions", [
                'subject' => 'Matematika',
                'question_count' => 5,
                'allow_repeat' => false,
            ])
            ->assertCreated()
            ->json('data.session');

        $s2Ids = array_column($s2['questions'], 'question_id');
        $this->assertCount(0, array_intersect($s1Ids, $s2Ids), 'Sesi 2 tidak boleh mengulang soal Sesi 1 selama soal baru masih tersedia.');

        // Complete Session 2 at a later timestamp
        $this->travel(5)->minutes();
        $this->actingAs($parent, 'sanctum')
            ->putJson("/api/v1/children/{$dafa->id}/question-bank/sessions/{$s2['id']}/answers", [
                'answers' => array_map(fn ($id) => ['question_id' => $id, 'selected_option' => 'B'], $s2Ids),
            ])
            ->assertOk();
        $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$dafa->id}/question-bank/sessions/{$s2['id']}/submit")
            ->assertOk();

        // Session 3 with allow_repeat=true requesting 10 should pull the 10 OLDEST-seen (from s1, avoiding s2!)
        $s3 = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$dafa->id}/question-bank/sessions", [
                'subject' => 'Matematika',
                'question_count' => 10,
                'allow_repeat' => true,
            ])
            ->assertCreated()
            ->json('data.session');

        $s3Ids = array_column($s3['questions'], 'question_id');
        $this->assertCount(10, array_unique($s3Ids));
        $this->assertCount(0, array_intersect($s2Ids, $s3Ids), 'Mode allow_repeat harus memprioritaskan soal terlama (S1) dan menghindari soal terbaru (S2).');
    }

    public function test_in_progress_session_never_leaks_answer_keys_or_explanations(): void
    {
        $this->importFull600Csv();
        $this->activateCleanDrafts(gradeLevel: 4);

        $parent = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $alya = ChildProfile::where('parent_user_id', $parent->id)->where('grade_level', 4)->firstOrFail();

        $forbidden = [
            'correct_option',
            'correct_option_snapshot',
            'correct_option_text',
            'kunci_jawaban',
            'explanation',
            'explanation_snapshot',
            'pembahasan',
            'is_correct',
            'score_percentage',
            'correct_count',
            'wrong_count',
            'questions_snapshot',
        ];

        $startRes = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$alya->id}/question-bank/sessions", ['question_count' => 5])
            ->assertCreated()
            ->json();
        $this->assertArrayDoesNotContainKeysRecursive($startRes, $forbidden);

        $sessionId = $startRes['data']['session']['id'];
        $firstQid = $startRes['data']['session']['questions'][0]['question_id'];

        $showRes = $this->actingAs($parent, 'sanctum')
            ->getJson("/api/v1/children/{$alya->id}/question-bank/sessions/{$sessionId}")
            ->assertOk()
            ->json();
        $this->assertArrayDoesNotContainKeysRecursive($showRes, $forbidden);

        $saveRes = $this->actingAs($parent, 'sanctum')
            ->putJson("/api/v1/children/{$alya->id}/question-bank/sessions/{$sessionId}/answers", [
                'answers' => [['question_id' => $firstQid, 'selected_option' => 'A']],
            ])
            ->assertOk()
            ->json();
        $this->assertArrayDoesNotContainKeysRecursive($saveRes, $forbidden);

        // Cannot sneak peek result endpoint while in_progress
        $this->actingAs($parent, 'sanctum')
            ->getJson("/api/v1/children/{$alya->id}/question-bank/sessions/{$sessionId}/result")
            ->assertStatus(422);

        // Parent also cannot see keys before child completes
        $this->actingAs($parent, 'sanctum')
            ->getJson("/api/v1/parent/children/{$alya->id}/question-bank/sessions/{$sessionId}")
            ->assertStatus(422);
    }

    public function test_server_side_grading_anti_tamper_duplicate_submit_and_immutable_snapshots(): void
    {
        $this->importFull600Csv();
        $this->activateCleanDrafts(gradeLevel: 4);

        $parent = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $admin = User::where('email', 'admin@majorfit.id')->firstOrFail();
        $alya = ChildProfile::where('parent_user_id', $parent->id)->where('grade_level', 4)->firstOrFail();
        $initialStars = $alya->total_stars;

        $started = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$alya->id}/question-bank/sessions", ['question_count' => 10])
            ->assertCreated()
            ->json('data.session');

        $sessionId = $started['id'];
        $questions = $started['questions'];

        // Lookup true keys from DB (server side only) to craft exact 7 correct + 3 wrong
        $firstNine = [];
        foreach (array_slice($questions, 0, 9) as $idx => $q) {
            $dbQ = AbilityBankQuestion::findOrFail($q['question_id']);
            $pickCorrect = $idx < 7;
            $choice = $pickCorrect
                ? $dbQ->correct_option
                : collect(['A', 'B', 'C', 'D'])->first(fn ($c) => $c !== $dbQ->correct_option);

            $firstNine[] = [
                'question_id' => $q['question_id'],
                'selected_option' => $choice,
                // Attempt client tampering — MUST be ignored!
                'is_correct' => true,
                'score_percentage' => 100,
                'correct_option' => $choice,
            ];
        }

        $this->actingAs($parent, 'sanctum')
            ->putJson("/api/v1/children/{$alya->id}/question-bank/sessions/{$sessionId}/answers", [
                'answers' => $firstNine,
                'score_percentage' => 100,
            ])
            ->assertOk();

        // Incomplete submit blocked with 422 + unanswered_orders = [10]
        $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$alya->id}/question-bank/sessions/{$sessionId}/submit")
            ->assertStatus(422)
            ->assertJsonPath('errors.unanswered_orders.0', 10);

        // Save 10th answer (wrong -> total 7/10 = 70%)
        $lastQ = AbilityBankQuestion::findOrFail($questions[9]['question_id']);
        $wrongChoice = collect(['A', 'B', 'C', 'D'])->first(fn ($c) => $c !== $lastQ->correct_option);

        $this->actingAs($parent, 'sanctum')
            ->putJson("/api/v1/children/{$alya->id}/question-bank/sessions/{$sessionId}/answers", [
                'answers' => [['question_id' => $lastQ->id, 'selected_option' => $wrongChoice]],
            ])
            ->assertOk();

        // Submit & verify exact server-side formula (7 / 10) * 100 = 70.0
        $result = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$alya->id}/question-bank/sessions/{$sessionId}/submit")
            ->assertOk()
            ->json('data');

        $this->assertSame(10, $result['answered_count']);
        $this->assertSame(7, $result['correct_count']);
        $this->assertSame(3, $result['wrong_count']);
        $this->assertEquals(70.0, $result['score_percentage']);
        $this->assertCount(10, $result['review_items']);
        $this->assertNotEmpty($result['review_items'][0]['explanation']);
        $this->assertGreaterThan($initialStars, $alya->fresh()->total_stars);

        $this->assertDatabaseHas('child_activity_logs', [
            'child_profile_id' => $alya->id,
            'event_type' => 'ability_bank_completed',
        ]);

        // Duplicate submit MUST return 409 Conflict
        $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$alya->id}/question-bank/sessions/{$sessionId}/submit")
            ->assertStatus(409);

        // IMMUTABLE SNAPSHOT TEST: Admin edits & soft-deletes (archives) first used question!
        $targetItem = $result['review_items'][0];
        $originalPrompt = $targetItem['question_text'];
        $originalKey = $targetItem['correct_option'];
        $originalExpl = $targetItem['explanation'];
        $targetQid = $targetItem['question_id'];
        $flippedKey = $originalKey === 'A' ? 'B' : 'A';

        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/v1/admin/question-bank/{$targetQid}", [
                'question_text' => 'TEKS SOAL SUDAH DIUBAH ADMIN TOTAL',
                'correct_option' => $flippedKey,
                'explanation' => 'PEMBAHASAN BARU ADMIN',
            ])
            ->assertOk();

        $this->actingAs($admin, 'sanctum')
            ->deleteJson("/api/v1/admin/question-bank/{$targetQid}")
            ->assertOk();

        // Historical child result AND parent detail MUST remain identical!
        $reloadedChild = $this->actingAs($parent, 'sanctum')
            ->getJson("/api/v1/children/{$alya->id}/question-bank/sessions/{$sessionId}/result")
            ->assertOk()
            ->json('data');

        $this->assertEquals(70.0, $reloadedChild['score_percentage']);
        $this->assertSame($originalPrompt, $reloadedChild['review_items'][0]['question_text']);
        $this->assertSame($originalKey, $reloadedChild['review_items'][0]['correct_option']);
        $this->assertSame($originalExpl, $reloadedChild['review_items'][0]['explanation']);
    }

    public function test_parent_academic_progress_separates_metrics_warns_difficulty_mismatch_and_isolates_children(): void
    {
        $this->importFull600Csv();
        $this->activateCleanDrafts(gradeLevel: 6);

        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rendi = User::where('email', 'ayah.rendi@parent.majorfit.id')->firstOrFail();
        $dafa = ChildProfile::where('parent_user_id', $nadia->id)->where('grade_level', 6)->firstOrFail();
        $alya = ChildProfile::where('parent_user_id', $nadia->id)->where('grade_level', 4)->firstOrFail();

        // Complete S1: Matematika Menengah (3/3 = 100%) — Kelas 6 Matematika has 11 Menengah & 7 Menantang
        $s1Id = $this->runControlledSession($nadia, $dafa, 'Matematika', 'Menengah', 3, 3);
        $this->travel(10)->minutes();
        // Complete S2: Matematika Menengah (2/3 = 66.67%) -> equivalent trend exists!
        $this->runControlledSession($nadia, $dafa, 'Matematika', 'Menengah', 3, 2);
        $this->travel(10)->minutes();
        // Complete S3: Matematika Menantang (1/3 = 33.33%) -> different dominant difficulty!
        $this->runControlledSession($nadia, $dafa, 'Matematika', 'Menantang', 3, 1);

        $progress = $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/parent/children/{$dafa->id}/question-bank/progress")
            ->assertOk()
            ->json('data');

        $this->assertTrue($progress['has_data']);
        // (A) Nilai Pengerjaan
        $this->assertSame(3, $progress['session_scores']['total_sessions']);
        $this->assertSame(9, $progress['session_scores']['total_questions_answered']);
        $this->assertSame(6, $progress['session_scores']['total_correct']);
        $this->assertEquals(33.33, $progress['session_scores']['latest_score_percentage']);
        // (B) Penguasaan Kompetensi
        $this->assertCount(1, $progress['competency_mastery']['by_subject']);
        $this->assertSame('Matematika', $progress['competency_mastery']['by_subject'][0]['subject']);
        // (C) Perkembangan Belajar (ONLY equivalent Matematika + Menengah has >= 2 sessions!)
        $this->assertTrue($progress['learning_progress']['has_comparable_trend']);
        $this->assertCount(1, $progress['learning_progress']['comparable_trends']);
        $this->assertSame('Menengah', $progress['learning_progress']['comparable_trends'][0]['difficulty']);
        $this->assertEquals(-33.33, $progress['learning_progress']['comparable_trends'][0]['delta_percentage']);
        $this->assertTrue($progress['learning_progress']['difficulty_mismatch_detected']);
        $this->assertNotEmpty($progress['learning_progress']['comparison_warning']);

        // Sibling isolation: Alya has NO data and CANNOT open Dafa's session!
        $alyaProgress = $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/parent/children/{$alya->id}/question-bank/progress")
            ->assertOk()
            ->json('data');
        $this->assertFalse($alyaProgress['has_data']);

        $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/parent/children/{$alya->id}/question-bank/sessions/{$s1Id}")
            ->assertNotFound();

        $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/children/{$alya->id}/question-bank/sessions/{$s1Id}")
            ->assertNotFound();

        // Cross-family isolation: Ayah Rendi gets 403!
        $this->actingAs($rendi, 'sanctum')
            ->getJson("/api/v1/parent/children/{$dafa->id}/question-bank/progress")
            ->assertForbidden();
    }

    public function test_admin_crud_filters_csv_upload_audit_log_and_rbac(): void
    {
        $admin = User::where('email', 'admin@majorfit.id')->firstOrFail();
        $parent = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();

        // Non-admin strictly blocked
        $this->actingAs($parent, 'sanctum')
            ->getJson('/api/v1/admin/question-bank')
            ->assertForbidden();

        // Upload real 600-row CSV via Admin HTTP endpoint (dry_run first, then real import)
        $uploadDry = new UploadedFile($this->csvPath, 'bank_600.csv', 'text/csv', null, true);
        $this->actingAs($admin, 'sanctum')
            ->post('/api/v1/admin/question-bank/import-csv', [
                'file' => $uploadDry,
                'dry_run' => '1',
                'strict_600' => '1',
            ], ['Accept' => 'application/json'])
            ->assertOk()
            ->assertJsonPath('data.dry_run', true)
            ->assertJsonPath('data.summary.inserted_count', 600);
        $this->assertSame(0, AbilityBankQuestion::count());

        $uploadReal = new UploadedFile($this->csvPath, 'bank_600.csv', 'text/csv', null, true);
        $this->actingAs($admin, 'sanctum')
            ->post('/api/v1/admin/question-bank/import-csv', [
                'file' => $uploadReal,
                'dry_run' => '0',
                'strict_600' => '1',
            ], ['Accept' => 'application/json'])
            ->assertOk()
            ->assertJsonPath('data.summary.inserted_count', 600)
            ->assertJsonPath('data.summary.needs_revision_count', 5);

        // Filter needs_revision -> returns exact 5
        $listRes = $this->actingAs($admin, 'sanctum')
            ->getJson('/api/v1/admin/question-bank?review_status=needs_revision')
            ->assertOk()
            ->json('data');

        $this->assertSame(5, $listRes['meta']['total']);
        $this->assertSame(600, $listRes['summary']['total_non_archived']);
        $this->assertNotEmpty($listRes['items'][0]['correct_option']);
        $this->assertNotEmpty($listRes['items'][0]['explanation']);

        // Reject case-sensitive duplicate options when creating, ALLOW capitalization-only difference!
        $this->actingAs($admin, 'sanctum')
            ->postJson('/api/v1/admin/question-bank', [
                'grade_level' => 2,
                'subject' => 'Bahasa Indonesia',
                'topic' => 'Huruf Kapital',
                'difficulty' => 'Mudah',
                'question_text' => 'Penulisan yang tepat adalah ....',
                'option_a' => 'Selasa',
                'option_b' => 'Selasa',
                'option_c' => 'selasa',
                'option_d' => 'SELASA',
                'correct_option' => 'A',
                'explanation' => 'Nama hari diawali huruf kapital.',
            ])
            ->assertStatus(422);

        $created = $this->actingAs($admin, 'sanctum')
            ->postJson('/api/v1/admin/question-bank', [
                'grade_level' => 2,
                'subject' => 'Bahasa Indonesia',
                'topic' => 'Huruf Kapital',
                'difficulty' => 'Mudah',
                'question_text' => 'Penulisan nama hari yang tepat adalah ....',
                'option_a' => 'Selasa',
                'option_b' => 'seLASA',
                'option_c' => 'selasa',
                'option_d' => 'SELASA',
                'correct_option' => 'A',
                'explanation' => 'Nama hari diawali huruf kapital.',
            ])
            ->assertCreated()
            ->json('data');

        $this->assertSame(101, $created['source_question_number']);

        // Fix K1-#18 and clear hard flags + activate
        $k1q18 = AbilityBankQuestion::where('grade_level', 1)->where('source_question_number', 18)->firstOrFail();
        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/v1/admin/question-bank/{$k1q18->id}", [
                'question_text' => 'Di keranjang ada 1 apel, 5 jeruk, dan 3 pisang. Buah yang jumlahnya paling banyak adalah ....',
                'correct_option' => 'B',
                'review_status' => 'active',
                'clear_hard_flags' => true,
            ])
            ->assertOk()
            ->assertJsonPath('data.review_status', 'active')
            ->assertJsonPath('data.has_hard_flags', false);

        // Verify batches & audit logs recorded
        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/v1/admin/question-bank/batches')
            ->assertOk()
            ->assertJsonCount(1, 'data');

        $this->assertTrue(AdminAuditLog::where('action', 'question_bank_csv_imported')->exists());
        $this->assertTrue(AdminAuditLog::where('action', 'question_bank_created')->exists());
        $this->assertTrue(AdminAuditLog::where('action', 'question_bank_updated')->exists());
    }

    private function runControlledSession(
        User $parent,
        ChildProfile $child,
        string $subject,
        string $difficulty,
        int $count,
        int $targetCorrect,
        bool $allowRepeat = false
    ): int {
        $sess = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$child->id}/question-bank/sessions", [
                'subject' => $subject,
                'difficulty' => $difficulty,
                'question_count' => $count,
                'allow_repeat' => $allowRepeat,
                'force_new' => true,
            ])
            ->assertCreated()
            ->json('data.session');

        $answers = [];
        foreach ($sess['questions'] as $idx => $q) {
            $dbQ = AbilityBankQuestion::findOrFail($q['question_id']);
            $pick = $idx < $targetCorrect
                ? $dbQ->correct_option
                : collect(['A', 'B', 'C', 'D'])->first(fn ($c) => $c !== $dbQ->correct_option);
            $answers[] = ['question_id' => $q['question_id'], 'selected_option' => $pick];
        }

        $this->actingAs($parent, 'sanctum')
            ->putJson("/api/v1/children/{$child->id}/question-bank/sessions/{$sess['id']}/answers", [
                'answers' => $answers,
            ])
            ->assertOk();

        $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$child->id}/question-bank/sessions/{$sess['id']}/submit")
            ->assertOk();

        return (int) $sess['id'];
    }
}
