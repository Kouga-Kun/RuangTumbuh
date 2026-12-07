<?php

namespace Tests\Feature;

use App\Models\AdminAuditLog;
use App\Models\ChildActivityResult;
use App\Models\ChildProfile;
use App\Models\PersonalityDimension;
use App\Models\PersonalityQuestion;
use App\Models\PersonalityQuestionOption;
use App\Models\PersonalityResult;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PersonalityExplorationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    private function pickOptionBySignalOrIndex(int $questionId, ?string $preferredSignal, int $fallbackIndex = 0): int
    {
        $opts = PersonalityQuestionOption::where('question_id', $questionId)->orderBy('sort_order')->get();
        if ($preferredSignal !== null) {
            $match = $opts->firstWhere('social_spectrum_signal', $preferredSignal);
            if ($match) {
                return $match->id;
            }
        }

        return $opts[$fallbackIndex % $opts->count()]->id;
    }

    private function completeSessionWithStrategy(User $parent, ChildProfile $child, callable $optionSelector, bool $forceNew = false): array
    {
        $started = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$child->id}/personality/sessions", ['force_new' => $forceNew])
            ->assertCreated()
            ->json('data');

        $sessionId = $started['id'];
        $questions = $started['questions'];
        $this->assertCount(12, $questions);

        $answers = [];
        foreach ($questions as $idx => $q) {
            $answers[] = [
                'question_id' => $q['id'],
                'option_id' => $optionSelector($q, $idx),
            ];
        }

        $this->actingAs($parent, 'sanctum')
            ->putJson("/api/v1/children/{$child->id}/personality/sessions/{$sessionId}/answers", [
                'current_question_index' => 11,
                'answers' => $answers,
            ])
            ->assertOk()
            ->assertJsonPath('data.answered_count', 12)
            ->assertJsonPath('data.is_complete_ready', true);

        return $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$child->id}/personality/sessions/{$sessionId}/submit")
            ->assertOk()
            ->json('data.result');
    }

    public function test_question_bank_has_twelve_unique_questions_per_band_covering_all_six_dimensions(): void
    {
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Rafi')->firstOrFail();   // 1-2
        $alya = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Alya')->firstOrFail();   // 3-4
        $dafa = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Dafa')->firstOrFail();   // 5-6

        $allPrompts = [];
        foreach ([[$rafi, '1-2'], [$alya, '3-4'], [$dafa, '5-6']] as [$child, $band]) {
            $res = $this->actingAs($nadia, 'sanctum')
                ->getJson("/api/v1/children/{$child->id}/personality/questions")
                ->assertOk()
                ->json('data');

            $this->assertSame($band, $res['grade_band']);
            $this->assertSame(12, $res['count']);
            $this->assertCount(12, $res['questions']);

            // Exact 2 questions for each of the 6 dimensions
            $dimCounts = array_count_values(array_column($res['questions'], 'dimension_code'));
            $this->assertCount(6, $dimCounts);
            foreach ($dimCounts as $dimCode => $cnt) {
                $this->assertSame(2, $cnt, "Expected 2 questions for {$dimCode} in band {$band}");
            }

            foreach ($res['questions'] as $q) {
                $this->assertSame($band, $q['grade_band']);
                $this->assertGreaterThanOrEqual(3, count($q['options']));
                $this->assertLessThanOrEqual(4, count($q['options']));
                $this->assertStringNotContainsString('introvert', mb_strtolower($q['prompt_text']));
                $this->assertStringNotContainsString('ekstrovert', mb_strtolower($q['prompt_text']));
                // No internal signal/tendency leaked to Child Mode question payload
                $this->assertArrayNotHasKey('social_spectrum_signal', $q['options'][0]);
                $this->assertArrayNotHasKey('is_correct', $q['options'][0]);
                $allPrompts[] = $q['prompt_text'];
            }
        }

        // All 36 prompts are completely unique across the 3 grade bands
        $this->assertCount(36, array_unique($allPrompts));
    }

    public function test_incomplete_session_cannot_produce_result_and_completed_session_rejects_duplicate_submit_and_preserves_history(): void
    {
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Rafi')->firstOrFail();
        $starsBefore = $rafi->total_stars;
        $otherResultsBefore = ChildActivityResult::where('child_profile_id', $rafi->id)->count();

        // Start session (idempotency check)
        $s1 = $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/personality/sessions", ['idempotency_key' => 'rafi-idem-1'])
            ->assertCreated()
            ->json('data');

        $resumed = $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/personality/sessions", ['idempotency_key' => 'rafi-idem-1'])
            ->assertOk()
            ->json('data');
        $this->assertSame($s1['id'], $resumed['id']);

        // Save only 3 of 12 answers
        $partial = array_map(
            static fn ($q) => ['question_id' => $q['id'], 'option_id' => $q['options'][0]['id']],
            array_slice($s1['questions'], 0, 3)
        );
        $this->actingAs($nadia, 'sanctum')
            ->putJson("/api/v1/children/{$rafi->id}/personality/sessions/{$s1['id']}/answers", [
                'current_question_index' => 3,
                'answers' => $partial,
            ])->assertOk();

        // Parent view marks incomplete session and DOES NOT fabricate a result
        $parentPending = $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/parent/children/{$rafi->id}/personality")
            ->assertOk()
            ->json('data');
        $this->assertTrue($parentPending['has_incomplete_session']);
        $this->assertNull($parentPending['latest_result']);

        // Submitting incomplete session MUST fail with 422
        $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/personality/sessions/{$s1['id']}/submit")
            ->assertStatus(422);
        $this->assertSame(0, PersonalityResult::where('child_profile_id', $rafi->id)->count());

        // Complete remaining 9 answers and submit
        $rest = array_map(
            static fn ($q) => ['question_id' => $q['id'], 'option_id' => $q['options'][0]['id']],
            array_slice($s1['questions'], 3)
        );
        $this->actingAs($nadia, 'sanctum')
            ->putJson("/api/v1/children/{$rafi->id}/personality/sessions/{$s1['id']}/answers", ['answers' => $rest])
            ->assertOk();

        $firstResult = $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/personality/sessions/{$s1['id']}/submit")
            ->assertOk()
            ->json('data.result');

        // Re-submitting same completed session MUST be rejected (409)
        $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/personality/sessions/{$s1['id']}/submit")
            ->assertStatus(409);

        // Editing answers of completed session MUST be rejected (422)
        $this->actingAs($nadia, 'sanctum')
            ->putJson("/api/v1/children/{$rafi->id}/personality/sessions/{$s1['id']}/answers", [
                'answers' => [['question_id' => $s1['questions'][0]['id'], 'option_id' => $s1['questions'][0]['options'][1]['id']]],
            ])->assertStatus(422);

        // Repeat exploration keeps previous history intact (now 2 snapshots)
        $secondResult = $this->completeSessionWithStrategy(
            $nadia,
            $rafi,
            fn ($q) => $this->pickOptionBySignalOrIndex($q['id'], 'extrovert_leaning', 2),
        );
        $this->assertNotSame($firstResult['id'], $secondResult['id']);

        $history = $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/parent/children/{$rafi->id}/personality")
            ->assertOk()
            ->json('data.history');
        $this->assertCount(2, $history);

        // Interest/ability test results & star count MUST NOT be altered by personality exploration
        $this->assertSame($starsBefore, $rafi->fresh()->total_stars);
        $this->assertSame($otherResultsBefore, ChildActivityResult::where('child_profile_id', $rafi->id)->count());
    }

    public function test_interpretation_patterns_cover_introvert_extrovert_ambivert_and_situational_without_percentages_or_omnivert_label(): void
    {
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rendi = User::where('email', 'ayah.rendi@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Rafi')->firstOrFail(); // Kls 2
        $alya = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Alya')->firstOrFail(); // Kls 4
        $dafa = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Dafa')->firstOrFail(); // Kls 6
        $kira = ChildProfile::where('parent_user_id', $rendi->id)->firstOrFail(); // Kls 3

        // 1) Rafi (Kls 2): consistent quiet/solo/small-group -> introvert_tendency
        $rafiKid = $this->completeSessionWithStrategy(
            $nadia,
            $rafi,
            fn ($q) => $this->pickOptionBySignalOrIndex($q['id'], 'introvert_leaning', 0),
        );

        // 2) Alya (Kls 4): consistent group/social -> extrovert_tendency
        $alyaKid = $this->completeSessionWithStrategy(
            $nadia,
            $alya,
            fn ($q) => $this->pickOptionBySignalOrIndex($q['id'], 'extrovert_leaning', 2),
        );

        // 3) Dafa (Kls 6): mixed introvert + extrovert across social/energy/teamwork -> ambivert_mixed
        $dafaKid = $this->completeSessionWithStrategy(
            $nadia,
            $dafa,
            fn ($q, int $i) => $this->pickOptionBySignalOrIndex($q['id'], ($i % 2 === 0) ? 'introvert_leaning' : 'extrovert_leaning', $i % 4),
        );

        // 4) Kira (Kls 3): situational choices -> situational_flexible (NEVER omnivert!)
        $kiraKid = $this->completeSessionWithStrategy(
            $rendi,
            $kira,
            fn ($q) => $this->pickOptionBySignalOrIndex($q['id'], 'situational', 3),
        );

        $expectations = [
            [$nadia, $rafi, $rafiKid, PersonalityResult::PATTERN_INTROVERT, ['Alya', 'Dafa', 'Kira']],
            [$nadia, $alya, $alyaKid, PersonalityResult::PATTERN_EXTROVERT, ['Rafi', 'Dafa', 'Kira']],
            [$nadia, $dafa, $dafaKid, PersonalityResult::PATTERN_AMBIVERT, ['Rafi', 'Alya', 'Kira']],
            [$rendi, $kira, $kiraKid, PersonalityResult::PATTERN_SITUATIONAL, ['Rafi', 'Alya', 'Dafa']],
        ];

        foreach ($expectations as [$parent, $child, $kidPayload, $expectedPattern, $otherNames]) {
            // Child Mode result MUST NEVER expose clinical terms or percentages
            $kidJsonLower = mb_strtolower(json_encode($kidPayload, JSON_UNESCAPED_UNICODE));
            $this->assertSame('Yuk, Kenali Kebiasaan dan Dirimu!', $kidPayload['title']);
            foreach (['introvert', 'ekstrovert', 'ambivert', 'omnivert', '%'] as $forbiddenForKids) {
                $this->assertStringNotContainsString($forbiddenForKids, $kidJsonLower, "Kid payload leaked '{$forbiddenForKids}' for {$child->nickname}");
            }

            // Parent result checks
            $parentData = $this->actingAs($parent, 'sanctum')
                ->getJson("/api/v1/parent/children/{$child->id}/personality")
                ->assertOk()
                ->json('data.latest_result');

            $code = $parentData['social_interaction_overview']['pattern_code'];
            $this->assertSame($expectedPattern, $code, "Unexpected pattern for {$child->nickname}");
            $this->assertNotSame('omnivert', $code);
            $this->assertContains($code, PersonalityResult::ALLOWED_PATTERNS);
            $this->assertFalse($parentData['social_interaction_overview']['is_permanent_label']);
            $this->assertCount(6, $parentData['dimensions']);
            $this->assertStringContainsString('bukan diagnosis', mb_strtolower($parentData['disclaimer']));

            $parentJsonLower = mb_strtolower(json_encode($parentData, JSON_UNESCAPED_UNICODE));
            foreach (['%', 'sudah pasti', 'anak adalah introvert', 'anak adalah ekstrovert', 'anak adalah ambivert', 'anak adalah omnivert', 'kepribadian buruk', 'omnivert'] as $forbiddenForResult) {
                $this->assertStringNotContainsString($forbiddenForResult, $parentJsonLower, "Parent result leaked '{$forbiddenForResult}'");
            }
            foreach ($otherNames as $other) {
                $this->assertStringNotContainsString($other, $parentData['general_summary']);
            }
        }
    }

    public function test_cross_family_isolation_and_separate_parent_observations(): void
    {
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rendi = User::where('email', 'ayah.rendi@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Rafi')->firstOrFail();
        $dafa = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Dafa')->firstOrFail();

        $rafiResult = $this->completeSessionWithStrategy(
            $nadia,
            $rafi,
            fn ($q) => $this->pickOptionBySignalOrIndex($q['id'], 'introvert_leaning', 0),
        );

        // Parent creates separate observation for Rafi
        $obs = $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/parent/children/{$rafi->id}/personality/observations", [
                'dimension_code' => 'NEW_SITUATIONS',
                'context_setting' => 'lingkungan_baru',
                'observed_tags' => ['Biasanya mengamati dahulu sebelum mencoba'],
                'notes' => 'Saat acara keluarga besar, Rafi mengamati sekitar 10 menit sebelum ikut bermain balok.',
            ])
            ->assertCreated()
            ->assertJsonPath('data.source_type', 'parent_observation')
            ->json('data');

        // Observation cannot mutate child's PersonalityResult & sits under separate key
        $view = $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/parent/children/{$rafi->id}/personality")
            ->assertOk()
            ->json('data');
        $this->assertCount(1, $view['parent_observations']['items']);
        $this->assertSame($rafiResult['id'], $view['latest_result']['id']);
        $this->assertSame(12, $view['latest_result']['answered_count']);
        $this->assertStringContainsString('terpisah', mb_strtolower($view['parent_observations']['source_notice']));

        // Sibling Dafa has ZERO observations and cannot fetch Rafi's result or observation
        $dafaView = $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/parent/children/{$dafa->id}/personality")
            ->assertOk()
            ->json('data');
        $this->assertCount(0, $dafaView['parent_observations']['items']);
        $this->assertNull($dafaView['latest_result']);

        $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/parent/children/{$dafa->id}/personality/results/{$rafiResult['id']}")
            ->assertNotFound();
        $this->actingAs($nadia, 'sanctum')
            ->deleteJson("/api/v1/parent/children/{$dafa->id}/personality/observations/{$obs['id']}")
            ->assertNotFound();

        // Cross-family parent (Ayah Rendi) blocked across all Rafi endpoints (403)
        $this->actingAs($rendi, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/personality/overview")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->postJson("/api/v1/children/{$rafi->id}/personality/sessions")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->getJson("/api/v1/parent/children/{$rafi->id}/personality")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->postJson("/api/v1/parent/children/{$rafi->id}/personality/observations", ['notes' => 'x'])->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->deleteJson("/api/v1/parent/children/{$rafi->id}/personality/observations/{$obs['id']}")->assertForbidden();

        // Owner can update & archive own observation
        $this->actingAs($nadia, 'sanctum')
            ->putJson("/api/v1/parent/children/{$rafi->id}/personality/observations/{$obs['id']}", ['notes' => 'Catatan diperbarui.'])
            ->assertOk()
            ->assertJsonPath('data.notes', 'Catatan diperbarui.');

        $this->actingAs($nadia, 'sanctum')
            ->deleteJson("/api/v1/parent/children/{$rafi->id}/personality/observations/{$obs['id']}")
            ->assertOk();
    }

    public function test_education_materials_include_all_four_terms_and_spectrum_excludes_omnivert(): void
    {
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();

        $edu = $this->actingAs($nadia, 'sanctum')
            ->getJson('/api/v1/parent/personality-education')
            ->assertOk()
            ->json('data');

        $this->assertSame('Memahami Kepribadian dan Karakter Anak', $edu['section_title']);
        // Spectrum bar has ONLY Introvert <-> Ambivert <-> Ekstrovert
        $this->assertSame('Introvert', $edu['spectrum_diagram']['left_label']);
        $this->assertStringContainsString('Ambivert', $edu['spectrum_diagram']['center_label']);
        $this->assertSame('Ekstrovert', $edu['spectrum_diagram']['right_label']);
        $this->assertStringNotContainsString('omnivert', mb_strtolower($edu['spectrum_diagram']['left_label'].$edu['spectrum_diagram']['center_label'].$edu['spectrum_diagram']['right_label']));

        // Comparison table contains all 4 terms with omnivert flagged as popular term only
        $terms = array_column($edu['comparison_table'], 'term_key');
        $this->assertSame(['introvert', 'ekstrovert', 'ambivert', 'omnivert'], $terms);
        $omniRow = collect($edu['comparison_table'])->firstWhere('term_key', 'omnivert');
        $this->assertTrue($omniRow['is_popular_term_only']);

        $omniMat = collect($edu['materials'])->firstWhere('term_key', 'omnivert');
        $this->assertNotNull($omniMat);
        $this->assertTrue($omniMat['is_popular_term_only']);
        $this->assertStringContainsString('bukan kategori psikologi baku', mb_strtolower($omniMat['popular_term_notice']));
        $this->assertCount(10, $edu['materials']);
    }

    public function test_admin_crud_questions_and_education_preserves_history_when_archiving_and_blocks_omnivert_signal(): void
    {
        $admin = User::where('email', 'admin@majorfit.id')->firstOrFail();
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Rafi')->firstOrFail();

        // RBAC: Parent blocked from admin endpoints
        $this->actingAs($nadia, 'sanctum')->getJson('/api/v1/admin/personality/questions')->assertForbidden();
        $this->actingAs($nadia, 'sanctum')->getJson('/api/v1/admin/personality/education')->assertForbidden();

        // Active counts: 12 per band (36 total)
        $list = $this->actingAs($admin, 'sanctum')->getJson('/api/v1/admin/personality/questions')->assertOk();
        $this->assertCount(36, $list->json('data'));
        $this->assertSame(12, $list->json('meta.active_count_by_band.1-2'));
        $this->assertSame(12, $list->json('meta.active_count_by_band.3-4'));
        $this->assertSame(12, $list->json('meta.active_count_by_band.5-6'));

        $socialDim = PersonalityDimension::where('code', PersonalityDimension::CODE_SOCIAL)->firstOrFail();

        // Reject < 3 options (422)
        $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/personality/questions', [
            'dimension_id' => $socialDim->id,
            'grade_band' => '1-2',
            'prompt_text' => 'Pertanyaan dengan hanya dua opsi?',
            'options' => [
                ['option_text' => 'Opsi satu', 'tendency_code' => 'quiet_solo', 'behavior_summary' => 'Perilaku satu'],
                ['option_text' => 'Opsi dua', 'tendency_code' => 'social_group', 'behavior_summary' => 'Perilaku dua'],
            ],
        ])->assertStatus(422);

        // Reject 'omnivert' social_spectrum_signal (422)
        $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/personality/questions', [
            'dimension_id' => $socialDim->id,
            'grade_band' => '1-2',
            'prompt_text' => 'Pertanyaan uji tolak sinyal omnivert?',
            'options' => [
                ['option_text' => 'Opsi satu', 'tendency_code' => 'quiet_solo', 'behavior_summary' => 'Perilaku satu', 'social_spectrum_signal' => 'omnivert'],
                ['option_text' => 'Opsi dua', 'tendency_code' => 'small_group', 'behavior_summary' => 'Perilaku dua'],
                ['option_text' => 'Opsi tiga', 'tendency_code' => 'social_group', 'behavior_summary' => 'Perilaku tiga'],
            ],
        ])->assertStatus(422);

        // Reject invalid tendency_code for dimension (422)
        $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/personality/questions', [
            'dimension_id' => $socialDim->id,
            'grade_band' => '1-2',
            'prompt_text' => 'Pertanyaan uji tolak tendency salah?',
            'options' => [
                ['option_text' => 'Opsi satu', 'tendency_code' => 'observe_first', 'behavior_summary' => 'Salah dimensi'],
                ['option_text' => 'Opsi dua', 'tendency_code' => 'small_group', 'behavior_summary' => 'Perilaku dua'],
                ['option_text' => 'Opsi tiga', 'tendency_code' => 'social_group', 'behavior_summary' => 'Perilaku tiga'],
            ],
        ])->assertStatus(422);

        // Create valid question + update it
        $createdQ = $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/personality/questions', [
            'dimension_id' => $socialDim->id,
            'grade_band' => '1-2',
            'prompt_text' => 'Saat bermain sore di halaman rumah, suasana mana yang paling kamu suka?',
            'options' => [
                ['option_text' => 'Main sendiri di teras dengan tenang.', 'tendency_code' => 'quiet_solo', 'behavior_summary' => 'Nyaman bermain tenang di teras.', 'social_spectrum_signal' => 'introvert_leaning'],
                ['option_text' => 'Main bersama satu teman tetangga.', 'tendency_code' => 'small_group', 'behavior_summary' => 'Nyaman bermain berdua.', 'social_spectrum_signal' => 'introvert_leaning'],
                ['option_text' => 'Main petak umpet ramai-ramai.', 'tendency_code' => 'social_group', 'behavior_summary' => 'Antusias main ramai-ramai.', 'social_spectrum_signal' => 'extrovert_leaning'],
            ],
        ])->assertCreated()->json('data');

        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/v1/admin/personality/questions/{$createdQ['id']}", [
                'prompt_text' => 'Saat bermain sore di teras rumah, suasana apa yang kamu pilih?',
            ])
            ->assertOk();

        // Rafi completes a session using a seeded question, THEN admin archives that used question -> historical result MUST stay intact!
        $rafiResult = $this->completeSessionWithStrategy(
            $nadia,
            $rafi,
            fn ($q) => $q['options'][0]['id'],
        );
        $usedQuestion = PersonalityQuestion::where('code', 'PERS_12_SOC_1')->firstOrFail();

        $this->actingAs($admin, 'sanctum')
            ->deleteJson("/api/v1/admin/personality/questions/{$usedQuestion->id}")
            ->assertOk()
            ->assertJsonPath('data.archived', true)
            ->assertJsonPath('data.answers_preserved', 1);

        // Historical snapshot remains completely intact with all 12 answers!
        $historyDetail = $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/parent/children/{$rafi->id}/personality/results/{$rafiResult['id']}")
            ->assertOk()
            ->json('data');
        $this->assertCount(12, $historyDetail['answers_snapshot']);
        $this->assertCount(6, $historyDetail['dimensions']);

        // Education CRUD + forced is_popular_term_only for omnivert
        $createdEdu = $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/personality/education', [
            'section_type' => 'practical_tips',
            'term_key' => 'omnivert',
            'title' => 'Catatan Tambahan Istilah Populer',
            'summary' => 'Ringkasan tambahan yang tetap non-diagnostik untuk orang tua.',
            'is_popular_term_only' => false, // Backend MUST force true for term_key=omnivert!
        ])->assertCreated()->json('data');
        $this->assertTrue($createdEdu['is_popular_term_only']);

        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/v1/admin/personality/education/{$createdEdu['id']}", ['title' => 'Catatan Tambahan Revisi'])
            ->assertOk()
            ->assertJsonPath('data.title', 'Catatan Tambahan Revisi');

        $this->actingAs($admin, 'sanctum')
            ->deleteJson("/api/v1/admin/personality/education/{$createdEdu['id']}")
            ->assertOk();

        // Audit logs recorded
        $this->assertTrue(AdminAuditLog::where('action', 'personality_question.created')->where('entity_id', $createdQ['id'])->exists());
        $this->assertTrue(AdminAuditLog::where('action', 'personality_question.archived')->where('entity_id', $usedQuestion->id)->exists());
        $this->assertTrue(AdminAuditLog::where('action', 'personality_education.created')->where('entity_id', $createdEdu['id'])->exists());
    }
}
