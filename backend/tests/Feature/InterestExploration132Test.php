<?php

namespace Tests\Feature;

use App\Models\AdminAuditLog;
use App\Models\ChildActivityLog;
use App\Models\ChildProfile;
use App\Models\InterestExplorationAnswer;
use App\Models\InterestExplorationDomain;
use App\Models\InterestExplorationDomainScore;
use App\Models\InterestExplorationQuestion;
use App\Models\InterestExplorationSnapshot;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Database\Seeders\InterestExploration132Seeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class InterestExploration132Test extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    private function assertKeysAbsentRecursive(array $payload, array $forbidden, string $path = 'root'): void
    {
        foreach ($payload as $k => $v) {
            $cur = $path . '.' . $k;
            if (is_string($k) && in_array($k, $forbidden, true)) {
                $this->fail("Field bobot internal '{$k}' tidak boleh muncul pada Child Mode payload ({$cur}).");
            }
            if (is_array($v)) {
                $this->assertKeysAbsentRecursive($v, $forbidden, $cur);
            }
        }
    }

    /**
     * @param  callable(array<string, mixed>, int): string  $responsePicker
     */
    private function completeOneSession(User $parent, ChildProfile $child, callable $responsePicker): array
    {
        $started = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$child->id}/interest-exploration/sessions")
            ->assertCreated()
            ->json('data.session');

        $questions = $started['questions'];
        $this->assertCount(11, $questions);

        $answers = [];
        foreach ($questions as $idx => $q) {
            $answers[] = [
                'question_id' => $q['question_id'],
                'response_code' => $responsePicker($q, $idx),
            ];
        }

        $this->actingAs($parent, 'sanctum')
            ->putJson("/api/v1/children/{$child->id}/interest-exploration/sessions/{$started['id']}/answers", [
                'answers' => $answers,
            ])
            ->assertOk();

        $result = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$child->id}/interest-exploration/sessions/{$started['id']}/submit")
            ->assertOk()
            ->json('data');

        return [
            'session' => $started,
            'result' => $result,
        ];
    }

    public function test_bank_has_exact_132_unique_questions_across_3_bands_and_11_domains_and_seeder_is_idempotent(): void
    {
        $this->assertSame(11, InterestExplorationDomain::count());
        $this->assertSame(6, InterestExplorationDomain::where('domain_group', 'riasec')->count());
        $this->assertSame(5, InterestExplorationDomain::where('domain_group', 'context_extension')->count());
        $this->assertSame(132, InterestExplorationQuestion::count());

        foreach (['1-2', '3-4', '5-6'] as $band) {
            $this->assertSame(44, InterestExplorationQuestion::where('grade_band', $band)->count());
            foreach (InterestExplorationDomain::all() as $dom) {
                $this->assertSame(
                    4,
                    InterestExplorationQuestion::where('grade_band', $band)->where('domain_id', $dom->id)->count(),
                    "Pasangan {$band} - {$dom->code} wajib berisi tepat 4 pertanyaan."
                );
            }
        }

        $all = InterestExplorationQuestion::all();
        $this->assertSame(132, $all->pluck('code')->unique()->count());
        $normTexts = $all->map(fn ($q) => mb_strtolower((string) preg_replace('/\s+/u', ' ', trim($q->question_text)), 'UTF-8'));
        $this->assertSame(132, $normTexts->unique()->count(), 'Tidak boleh ada pertanyaan duplikat!');

        // Verify all 4 canonical response options exist on every question
        foreach ($all as $q) {
            $this->assertCount(4, $q->response_options ?? []);
        }

        // Admin edit must survive re-seeding (idempotency without overwriting edits)
        $first = InterestExplorationQuestion::where('code', 'MF-MIN-G12-REA-01')->firstOrFail();
        $first->update(['question_text' => 'Teks revisi admin sementara untuk uji idempotensi?']);

        $this->seed(InterestExploration132Seeder::class);

        $this->assertSame(132, InterestExplorationQuestion::count());
        $this->assertSame('Teks revisi admin sementara untuk uji idempotensi?', $first->fresh()->question_text);
    }

    public function test_grade_band_routing_for_grade_1_3_6_ignores_client_override_and_preserves_history_on_grade_change(): void
    {
        $parent = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();

        $grade1 = ChildProfile::create([
            'parent_user_id' => $parent->id,
            'nickname' => 'BimaK1',
            'full_name' => 'Bima Kelas 1',
            'grade_level' => 1,
            'grade_band' => '1-2',
            'avatar_code' => 'star',
            'theme_color' => 'sky',
            'is_active' => true,
        ]);
        $grade3 = ChildProfile::create([
            'parent_user_id' => $parent->id,
            'nickname' => 'CacaK3',
            'full_name' => 'Caca Kelas 3',
            'grade_level' => 3,
            'grade_band' => '3-4',
            'avatar_code' => 'explorer',
            'theme_color' => 'teal',
            'is_active' => true,
        ]);
        $grade6 = ChildProfile::where('parent_user_id', $parent->id)->where('grade_level', 6)->firstOrFail();

        // Client attempts to spoof grade_band = '5-6' for a Grade 1 child -> backend ignores & serves '1-2'!
        $s1 = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$grade1->id}/interest-exploration/sessions", [
                'grade_band' => '5-6',
                'grade_level' => 6,
            ])
            ->assertCreated()
            ->json('data.session');

        $this->assertSame('1-2', $s1['grade_band']);
        foreach ($s1['questions'] as $q) {
            $this->assertSame('1-2', $q['grade_band']);
            $this->assertStringStartsWith('MF-MIN-G12-', $q['code']);
        }

        // Grade 3 -> '3-4'
        $s3 = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$grade3->id}/interest-exploration/sessions")
            ->assertCreated()
            ->json('data.session');
        $this->assertSame('3-4', $s3['grade_band']);
        foreach ($s3['questions'] as $q) {
            $this->assertStringStartsWith('MF-MIN-G34-', $q['code']);
        }

        // Grade 6 -> '5-6'
        $s6 = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$grade6->id}/interest-exploration/sessions")
            ->assertCreated()
            ->json('data.session');
        $this->assertSame('5-6', $s6['grade_band']);
        foreach ($s6['questions'] as $q) {
            $this->assertStringStartsWith('MF-MIN-G56-', $q['code']);
        }

        // Complete a '1-2' session for Grade 2 Rafi, then promote Rafi to Grade 3 -> history preserved!
        $rafi = ChildProfile::where('parent_user_id', $parent->id)->where('grade_level', 2)->firstOrFail();
        $this->completeOneSession($parent, $rafi, fn () => 'interested');

        $this->actingAs($parent, 'sanctum')
            ->putJson("/api/v1/parent/children/{$rafi->id}", ['grade_level' => 3])
            ->assertOk()
            ->assertJsonPath('data.grade_band', '3-4');

        // Next session automatically uses 3-4 bank
        $nextSess = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/interest-exploration/sessions")
            ->assertCreated()
            ->json('data.session');
        $this->assertSame('3-4', $nextSess['grade_band']);

        // Archived 1-2 history MUST still exist and be readable!
        $archivedSummary = $this->actingAs($parent, 'sanctum')
            ->getJson("/api/v1/parent/children/{$rafi->id}/interest-exploration/summary?grade_band=1-2")
            ->assertOk()
            ->json('data');

        $this->assertTrue($archivedSummary['has_data']);
        $this->assertTrue($archivedSummary['is_viewing_archived_band']);
        $this->assertSame(1, $archivedSummary['overview_metrics']['sessions_completed_in_band']);
        $this->assertContains('1-2', $archivedSummary['available_history_bands']);
        $this->assertContains('3-4', $archivedSummary['available_history_bands']);
    }

    public function test_four_session_cycle_covers_all_44_questions_without_repetition_and_rolls_to_cycle_2(): void
    {
        $parent = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $alya = ChildProfile::where('parent_user_id', $parent->id)->where('grade_level', 4)->firstOrFail();

        $seenQuestionIds = [];
        for ($s = 1; $s <= 4; $s++) {
            $run = $this->completeOneSession($parent, $alya, fn () => 'interested');
            $sess = $run['session'];

            $this->assertSame(1, $sess['cycle_number']);
            $this->assertSame($s, $sess['session_in_cycle']);
            $this->assertCount(11, $sess['questions']);

            // Exactly 1 question per each of the 11 distinct domains
            $domainCodes = array_column($sess['questions'], 'domain_code');
            $this->assertCount(11, array_unique($domainCodes), "Sesi {$s} wajib memiliki tepat 1 pertanyaan dari tiap 11 bidang.");

            foreach ($sess['questions'] as $q) {
                $this->assertNotContains(
                    $q['question_id'],
                    $seenQuestionIds,
                    "Pertanyaan {$q['code']} berulang sebelum siklus 44 pertanyaan selesai!"
                );
                $seenQuestionIds[] = $q['question_id'];
            }
        }

        // All 44 unique questions for band 3-4 covered!
        $this->assertCount(44, array_unique($seenQuestionIds));

        // Starting Session 5 automatically advances to Cycle 2, Session 1!
        $cycle2Sess = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$alya->id}/interest-exploration/sessions")
            ->assertCreated()
            ->json('data.session');

        $this->assertSame(2, $cycle2Sess['cycle_number']);
        $this->assertSame(1, $cycle2Sess['session_in_cycle']);
        $this->assertCount(11, $cycle2Sess['questions']);
        $this->assertSame(4, InterestExplorationSnapshot::where('child_profile_id', $alya->id)->count());
    }

    public function test_child_flow_back_overwrite_idempotent_save_resume_and_no_weights_exposed(): void
    {
        $parent = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $parent->id)->where('grade_level', 2)->firstOrFail();
        $initialStars = $rafi->total_stars;

        $startPayload = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/interest-exploration/sessions")
            ->assertCreated()
            ->json();

        // Child payload must NOT leak internal numeric weights!
        $this->assertKeysAbsentRecursive($startPayload, ['response_score', 'score', 'weight', 'raw_score_sum']);

        $sess = $startPayload['data']['session'];
        $sid = $sess['id'];
        $q0 = $sess['questions'][0]['question_id'];

        // Save Q1 twice with same payload (duplicate request -> zero duplicate rows!)
        $this->actingAs($parent, 'sanctum')
            ->putJson("/api/v1/children/{$rafi->id}/interest-exploration/sessions/{$sid}/answers", [
                'answers' => [['question_id' => $q0, 'response_code' => 'not_interested']],
                'current_question_index' => 0,
            ])
            ->assertOk();

        // Child navigates back & changes answer on Q1
        $saveRes = $this->actingAs($parent, 'sanctum')
            ->putJson("/api/v1/children/{$rafi->id}/interest-exploration/sessions/{$sid}/answers", [
                'answers' => [['question_id' => $q0, 'response_code' => 'very_interested']],
                'current_question_index' => 1,
            ])
            ->assertOk()
            ->json();

        $this->assertKeysAbsentRecursive($saveRes, ['response_score', 'score']);
        $this->assertSame(1, InterestExplorationAnswer::where('session_id', $sid)->count());
        $this->assertSame(3, InterestExplorationAnswer::where('session_id', $sid)->firstOrFail()->numeric_score);

        // Child leaves & resumes session -> same ID, saved answer intact!
        $resumed = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/interest-exploration/sessions")
            ->assertOk()
            ->json('data');

        $this->assertTrue($resumed['resumed']);
        $this->assertSame($sid, $resumed['session']['id']);
        $this->assertSame(1, $resumed['session']['answered_count']);
        $this->assertSame(1, $resumed['session']['current_question_index']);

        // Incomplete submit blocked with 422
        $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/interest-exploration/sessions/{$sid}/submit")
            ->assertStatus(422)
            ->assertJsonCount(10, 'errors.unanswered_orders');

        // Fill remaining 10 questions & submit
        $remaining = [];
        foreach (array_slice($sess['questions'], 1) as $q) {
            $remaining[] = ['question_id' => $q['question_id'], 'response_code' => 'interested'];
        }
        $this->actingAs($parent, 'sanctum')
            ->putJson("/api/v1/children/{$rafi->id}/interest-exploration/sessions/{$sid}/answers", [
                'answers' => $remaining,
            ])
            ->assertOk();

        $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/interest-exploration/sessions/{$sid}/submit")
            ->assertOk()
            ->assertJsonPath('data.stars_earned', 3);

        $this->assertSame($initialStars + 3, $rafi->fresh()->total_stars);
        $this->assertTrue(
            ChildActivityLog::where('child_profile_id', $rafi->id)
                ->where('event_type', 'interest_exploration_132_completed')
                ->exists()
        );

        // Duplicate submit -> 409 Conflict
        $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/interest-exploration/sessions/{$sid}/submit")
            ->assertStatus(409);
    }

    public function test_null_safe_scoring_formula_no_double_counting_and_interpretation_tiers(): void
    {
        $parent = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $dafa = ChildProfile::where('parent_user_id', $parent->id)->where('grade_level', 6)->firstOrFail();

        // Script exact 4-session response matrix per domain:
        $matrix = [
            // Prompt Bagian 5 example: (3 + 2 + 3) / (3 * 3) * 100 = 88.89!
            'ART' => ['very_interested', 'interested', 'unknown_not_tried', 'very_interested'],
            // All NULL -> score strictly NULL (NOT 0!)
            'INV' => ['unknown_not_tried', 'unknown_not_tried', 'unknown_not_tried', 'unknown_not_tried'],
            // Only 1 valid answer -> score preliminary, can_show_tendency = false!
            'SOC' => ['very_interested', 'unknown_not_tried', 'unknown_not_tried', 'unknown_not_tried'],
            // Exactly 2 valid -> (3 + 2) / 6 * 100 = 83.33, can_show_tendency = true, meets_pdf_threshold = false
            'ENT' => ['very_interested', 'interested', 'unknown_not_tried', 'unknown_not_tried'],
            // 3 explicit zeros + 1 NULL -> score 0.0 (valid = 3, distinct from NULL!)
            'CON' => ['not_interested', 'not_interested', 'not_interested', 'unknown_not_tried'],
            // REA = all 0, while DIG (context overlapping REA/INV/ART) = all 3 -> proves NO double-counting!
            'REA' => ['not_interested', 'not_interested', 'not_interested', 'not_interested'],
            'DIG' => ['very_interested', 'very_interested', 'very_interested', 'very_interested'],
            'ALM' => ['interested', 'interested', 'interested', 'interested'],
            'OLA' => ['unknown_not_tried', 'interested', 'unknown_not_tried', 'not_interested'],
            'KES' => ['not_interested', 'interested', 'very_interested', 'very_interested'],
            'BUD' => ['interested', 'unknown_not_tried', 'very_interested', 'interested'],
        ];

        for ($s = 0; $s < 4; $s++) {
            $this->completeOneSession($parent, $dafa, fn (array $q) => $matrix[$q['domain_code']][$s]);
            $this->travel(1)->day();
        }

        // Verify raw DB preserves SQL NULL strictly for unknown_not_tried
        $invDbAnswers = InterestExplorationAnswer::where('child_profile_id', $dafa->id)
            ->where('domain_code', 'INV')
            ->get();
        $this->assertCount(4, $invDbAnswers);
        foreach ($invDbAnswers as $a) {
            $this->assertNull($a->getRawOriginal('response_score'), 'unknown_not_tried WAJIB tersimpan sebagai NULL, bukan 0!');
        }

        $summary = $this->actingAs($parent, 'sanctum')
            ->getJson("/api/v1/parent/children/{$dafa->id}/interest-exploration/summary")
            ->assertOk()
            ->json('data');

        $byCode = collect($summary['domains'])->keyBy('code');

        // ART: (3+2+3)/(3*3)*100 = 88.89
        $this->assertEquals(88.89, $byCode['ART']['interest_score']);
        $this->assertSame(3, $byCode['ART']['valid_answers_count']);
        $this->assertSame(1, $byCode['ART']['null_answers_count']);
        $this->assertTrue($byCode['ART']['can_show_tendency']);
        $this->assertTrue($byCode['ART']['meets_pdf_threshold']);
        $this->assertSame('consistent_interest', $byCode['ART']['interpretation_code']);

        // INV: strictly NULL, NOT 0!
        $this->assertNull($byCode['INV']['interest_score']);
        $this->assertSame(0, $byCode['INV']['valid_answers_count']);
        $this->assertSame(4, $byCode['INV']['null_answers_count']);
        $this->assertFalse($byCode['INV']['can_show_tendency']);
        $this->assertSame('insufficient_data', $byCode['INV']['interpretation_code']);

        // Confirm DB column interest_score is also SQL NULL
        $invScoreRow = InterestExplorationDomainScore::where('child_profile_id', $dafa->id)
            ->where('domain_code', 'INV')
            ->firstOrFail();
        $this->assertNull($invScoreRow->getRawOriginal('interest_score'));

        // SOC: 1 valid -> NOT enough for tendency!
        $this->assertSame(1, $byCode['SOC']['valid_answers_count']);
        $this->assertSame(3, $byCode['SOC']['null_answers_count']);
        $this->assertTrue($byCode['SOC']['is_preliminary']);
        $this->assertFalse($byCode['SOC']['can_show_tendency']);
        $this->assertSame('early_signal', $byCode['SOC']['interpretation_code']);

        // ENT: 2 valid -> emerging tendency (min 2 Prompt), meets_pdf_threshold = false (< 3)
        $this->assertEquals(83.33, $byCode['ENT']['interest_score']);
        $this->assertSame(2, $byCode['ENT']['valid_answers_count']);
        $this->assertTrue($byCode['ENT']['can_show_tendency']);
        $this->assertFalse($byCode['ENT']['meets_pdf_threshold']);
        $this->assertSame('emerging_tendency', $byCode['ENT']['interpretation_code']);

        // CON: 3 explicit zeros -> 0.0 (NOT null!)
        $this->assertNotNull($byCode['CON']['interest_score']);
        $this->assertEquals(0.0, $byCode['CON']['interest_score']);
        $this->assertSame('low_current_interest', $byCode['CON']['interpretation_code']);

        // NO double counting: DIG = 100.0 did NOT inflate REA (still 0.0) or INV (still null) or ART (still 88.89)!
        $this->assertEquals(100.0, $byCode['DIG']['interest_score']);
        $this->assertEquals(0.0, $byCode['REA']['interest_score']);
        $this->assertNull($byCode['INV']['interest_score']);

        // Trend over time populated across the 4 snapshots!
        $this->assertTrue($summary['trend_over_time']['has_trend']);
        $this->assertSame(4, $summary['trend_over_time']['snapshot_count']);
        $this->assertCount(4, $summary['sessions_history']);
        $this->assertNotNull($summary['last_explored_at']);
    }

    public function test_two_same_grade_children_isolation_and_home_recommendation_integration(): void
    {
        $parent = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();

        $childA = ChildProfile::create([
            'parent_user_id' => $parent->id,
            'nickname' => 'KembarA',
            'full_name' => 'Kembar A',
            'grade_level' => 4,
            'grade_band' => '3-4',
            'avatar_code' => 'star',
            'theme_color' => 'sky',
            'is_active' => true,
        ]);
        $childB = ChildProfile::create([
            'parent_user_id' => $parent->id,
            'nickname' => 'KembarB',
            'full_name' => 'Kembar B',
            'grade_level' => 4,
            'grade_band' => '3-4',
            'avatar_code' => 'rocket',
            'theme_color' => 'teal',
            'is_active' => true,
        ]);

        // Child A completes 2 sessions strongly liking ART & BUD
        for ($i = 0; $i < 2; $i++) {
            $this->completeOneSession($parent, $childA, fn (array $q) => in_array($q['domain_code'], ['ART', 'BUD'], true) ? 'very_interested' : 'not_interested');
        }
        // Child B completes 2 sessions strongly liking INV & DIG
        for ($i = 0; $i < 2; $i++) {
            $this->completeOneSession($parent, $childB, fn (array $q) => in_array($q['domain_code'], ['INV', 'DIG'], true) ? 'very_interested' : 'not_interested');
        }

        $sumA = collect($this->actingAs($parent, 'sanctum')->getJson("/api/v1/parent/children/{$childA->id}/interest-exploration/summary")->assertOk()->json('data.domains'))->keyBy('code');
        $sumB = collect($this->actingAs($parent, 'sanctum')->getJson("/api/v1/parent/children/{$childB->id}/interest-exploration/summary")->assertOk()->json('data.domains'))->keyBy('code');

        $this->assertEquals(100.0, $sumA['ART']['interest_score']);
        $this->assertEquals(0.0, $sumA['INV']['interest_score']);
        $this->assertEquals(0.0, $sumB['ART']['interest_score']);
        $this->assertEquals(100.0, $sumB['INV']['interest_score']);

        // Existing ParentRecommendationService (7 home activities) automatically integrates Kenali Minatku 132!
        $homeRec = $this->actingAs($parent, 'sanctum')
            ->getJson("/api/v1/parent/children/{$childA->id}/home-activities")
            ->assertOk()
            ->json('data');

        $this->assertSame(7, $homeRec['count']);
        $this->assertSame('personalized', $homeRec['mode']);
        $this->assertTrue($homeRec['data_sources']['has_interest_132_data']);
        $this->assertSame(2, $homeRec['data_sources']['interest_132_sessions_used']);
        $labelsText = implode(' | ', $homeRec['data_sources']['labels']);
        $this->assertStringContainsString('Kenali Minatku 132', $labelsText);
    }

    public function test_security_auth_cross_family_wrong_child_and_score_tampering(): void
    {
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rendi = User::where('email', 'ayah.rendi@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->where('grade_level', 2)->firstOrFail();
        $alya = ChildProfile::where('parent_user_id', $nadia->id)->where('grade_level', 4)->firstOrFail();

        // Unauthenticated -> 401
        $this->getJson("/api/v1/children/{$rafi->id}/interest-exploration/overview")->assertUnauthorized();
        $this->getJson("/api/v1/parent/children/{$rafi->id}/interest-exploration/summary")->assertUnauthorized();
        $this->getJson('/api/v1/admin/interest-exploration/questions')->assertUnauthorized();

        // Cross-family -> 403
        $this->actingAs($rendi, 'sanctum')
            ->getJson("/api/v1/children/{$rafi->id}/interest-exploration/overview")
            ->assertForbidden();
        $this->actingAs($rendi, 'sanctum')
            ->getJson("/api/v1/parent/children/{$rafi->id}/interest-exploration/summary")
            ->assertForbidden();
        $this->actingAs($rendi, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/interest-exploration/sessions")
            ->assertForbidden();

        // Non-admin on admin endpoints -> 403
        $this->actingAs($nadia, 'sanctum')
            ->getJson('/api/v1/admin/interest-exploration/questions')
            ->assertForbidden();

        // Client score tampering ignored by server
        $sess = $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/interest-exploration/sessions")
            ->assertCreated()
            ->json('data.session');

        $q0 = $sess['questions'][0]['question_id'];
        $q1 = $sess['questions'][1]['question_id'];

        $this->actingAs($nadia, 'sanctum')
            ->putJson("/api/v1/children/{$rafi->id}/interest-exploration/sessions/{$sess['id']}/answers", [
                'answers' => [
                    ['question_id' => $q0, 'response_code' => 'not_interested', 'response_score' => 999, 'score' => 3],
                    ['question_id' => $q1, 'response_code' => 'unknown_not_tried', 'response_score' => 0, 'score' => 0],
                ],
            ])
            ->assertOk();

        $ans0 = InterestExplorationAnswer::where('session_id', $sess['id'])->where('question_id', $q0)->firstOrFail();
        $ans1 = InterestExplorationAnswer::where('session_id', $sess['id'])->where('question_id', $q1)->firstOrFail();
        $this->assertSame(0, $ans0->numeric_score);
        $this->assertNull($ans1->getRawOriginal('response_score'));

        // Sibling session lookup via wrong child_id -> 404
        $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/children/{$alya->id}/interest-exploration/sessions/{$sess['id']}")
            ->assertNotFound();
    }

    public function test_admin_crud_filters_non_destructive_archive_and_snapshot_preservation(): void
    {
        $admin = User::where('email', 'admin@majorfit.id')->firstOrFail();
        $parent = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $parent->id)->where('grade_level', 2)->firstOrFail();

        // Child completes 1 session so 11 questions have live answers
        $run = $this->completeOneSession($parent, $rafi, fn () => 'very_interested');
        $usedQ = $run['session']['questions'][0];
        $usedQid = $usedQ['question_id'];
        $originalText = $usedQ['question_text'];
        $sid = $run['session']['id'];

        // Admin filters by grade_band & domain_code
        $filtered = $this->actingAs($admin, 'sanctum')
            ->getJson('/api/v1/admin/interest-exploration/questions?grade_band=1-2&domain_code=ART')
            ->assertOk()
            ->json('data');

        $this->assertSame(4, $filtered['meta']['total']);
        $this->assertSame(132, $filtered['summary']['total_non_archived']);
        $this->assertCount(4, $filtered['response_scale']);

        // Admin rejects duplicate text in same band
        $this->actingAs($admin, 'sanctum')
            ->postJson('/api/v1/admin/interest-exploration/questions', [
                'domain_code' => $usedQ['domain_code'],
                'grade_band' => '1-2',
                'question_text' => $originalText,
            ])
            ->assertStatus(422);

        // Admin adds new custom question
        $created = $this->actingAs($admin, 'sanctum')
            ->postJson('/api/v1/admin/interest-exploration/questions', [
                'domain_code' => 'DIG',
                'grade_band' => '5-6',
                'question_text' => 'Kamu diajak mencoba membuat komik digital interaktif bersama tim. Seberapa tertarik kamu?',
            ])
            ->assertCreated()
            ->json('data');
        $this->assertSame('MF-MIN-G56-DIG-05', $created['code']);

        // Admin edits & archives an ALREADY ANSWERED question -> snapshot MUST remain unchanged!
        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/v1/admin/interest-exploration/questions/{$usedQid}", [
                'question_text' => 'TEKS BARU SETELAH REVISI ADMIN UNTUK SESI MENDATANG?',
            ])
            ->assertOk();

        $this->actingAs($admin, 'sanctum')
            ->deleteJson("/api/v1/admin/interest-exploration/questions/{$usedQid}")
            ->assertOk()
            ->assertJsonPath('success', true);

        $detail = $this->actingAs($parent, 'sanctum')
            ->getJson("/api/v1/parent/children/{$rafi->id}/interest-exploration/sessions/{$sid}")
            ->assertOk()
            ->json('data');

        $this->assertSame($originalText, $detail['answers'][0]['question_text']);
        $this->assertTrue(AdminAuditLog::where('action', 'interest_132_question_created')->exists());
        $this->assertTrue(AdminAuditLog::where('action', 'interest_132_question_updated')->exists());
        $this->assertTrue(AdminAuditLog::where('action', 'interest_132_question_archived')->exists());
    }
}
