<?php

namespace Tests\Feature;

use App\Models\Career;
use App\Models\ChildProfile;
use App\Models\SdActivity;
use App\Models\SdActivityOption;
use App\Models\SdActivityQuestion;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MajorFitIntegrationValidationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_full_ten_step_integration_across_all_three_grade_bands_with_resume_and_exact_star_math(): void
    {
        // Step 1: Parent logs in with real Sanctum token
        $login = $this->postJson('/api/v1/auth/login', [
            'email' => 'ibu.nadia@parent.majorfit.id',
            'password' => 'ParentMajorFit123!',
        ])->assertOk();
        $token = $login->json('data.token');

        $profiles = [
            ['nickname' => 'Rafi', 'band' => '1-2', 'int' => 'SD_KENALI_DIRI_12', 'abl' => 'SD_ASAH_KEMAMPUAN_12'],
            ['nickname' => 'Alya', 'band' => '3-4', 'int' => 'SD_KENALI_DIRI_34', 'abl' => 'SD_ASAH_KEMAMPUAN_34'],
            ['nickname' => 'Dafa', 'band' => '5-6', 'int' => 'SD_KENALI_DIRI_56', 'abl' => 'SD_ASAH_KEMAMPUAN_56'],
        ];

        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();

        foreach ($profiles as $p) {
            $child = ChildProfile::where('parent_user_id', $nadia->id)
                ->where('nickname', $p['nickname'])
                ->firstOrFail();

            // Step 2-3: Enter Child Mode dashboard
            $this->withToken($token)
                ->getJson("/api/v1/children/{$child->id}/dashboard")
                ->assertOk()
                ->assertJsonPath('data.child.grade_band', $p['band']);

            // Step 4: Interest Exploration (with partial save + interrupted attempt RESUME!)
            $intAct = SdActivity::where('code', $p['int'])->with('questions.options')->firstOrFail();
            $startInt = $this->withToken($token)
                ->postJson("/api/v1/children/{$child->id}/activities/{$intAct->id}/attempts")
                ->assertCreated();
            $intAttemptId = $startInt->json('data.id');

            $qs = $intAct->questions->values();
            // Save first 2 answers then simulate closing tab
            $this->withToken($token)
                ->putJson("/api/v1/children/{$child->id}/attempts/{$intAttemptId}/answers", [
                    'current_question_index' => 2,
                    'answers' => [
                        ['question_id' => $qs[0]->id, 'option_id' => $qs[0]->options->first()->id],
                        ['question_id' => $qs[1]->id, 'option_id' => $qs[1]->options->first()->id],
                    ],
                ])->assertOk();

            // Resume interrupted attempt -> returns 200 with same ID, index 2, and 2 saved answers
            $resumed = $this->withToken($token)
                ->postJson("/api/v1/children/{$child->id}/activities/{$intAct->id}/attempts")
                ->assertOk()
                ->assertJsonPath('data.id', $intAttemptId)
                ->assertJsonPath('data.current_question_index', 2);
            $this->assertCount(2, $resumed->json('data.answers'));

            // Attempting early submit while incomplete MUST fail with 422
            $this->withToken($token)
                ->postJson("/api/v1/children/{$child->id}/attempts/{$intAttemptId}/submit")
                ->assertStatus(422);

            // Answer remaining questions and submit
            $remaining = [];
            foreach ($qs->slice(2) as $q) {
                $remaining[] = ['question_id' => $q->id, 'option_id' => $q->options->first()->id];
            }
            $this->withToken($token)
                ->putJson("/api/v1/children/{$child->id}/attempts/{$intAttemptId}/answers", [
                    'current_question_index' => $qs->count() - 1,
                    'answers' => $remaining,
                ])->assertOk();

            $intOutcome = $this->withToken($token)
                ->postJson("/api/v1/children/{$child->id}/attempts/{$intAttemptId}/submit")
                ->assertOk();
            $intStars = (int) $intOutcome->json('data.result.stars_earned');

            // Step 5: Ability Challenge
            $ablAct = SdActivity::where('code', $p['abl'])->with('questions.options')->firstOrFail();
            $startAbl = $this->withToken($token)
                ->postJson("/api/v1/children/{$child->id}/activities/{$ablAct->id}/attempts")
                ->assertCreated();
            $ablAttemptId = $startAbl->json('data.id');

            $ablAnswers = [];
            foreach ($ablAct->questions as $q) {
                $correct = $q->options->firstWhere('is_correct', true);
                $ablAnswers[] = ['question_id' => $q->id, 'option_id' => $correct->id];
            }
            $this->withToken($token)
                ->putJson("/api/v1/children/{$child->id}/attempts/{$ablAttemptId}/answers", ['answers' => $ablAnswers])
                ->assertOk();

            $ablOutcome = $this->withToken($token)
                ->postJson("/api/v1/children/{$child->id}/attempts/{$ablAttemptId}/submit")
                ->assertOk()
                ->assertJsonPath('data.result.overall_score', 100);
            $ablStars = (int) $ablOutcome->json('data.result.stars_earned');

            // Favorite a grade-appropriate career
            $careerId = $this->withToken($token)
                ->getJson("/api/v1/children/{$child->id}/careers")
                ->assertOk()
                ->json('data.0.id');
            $this->withToken($token)
                ->postJson("/api/v1/children/{$child->id}/favorite-careers/{$careerId}")
                ->assertOk()
                ->assertJsonPath('data.is_favorited', true);

            // Step 6-7: Verify exact star math (no duplicate badge bonus!)
            $childFresh = $child->fresh();
            $badgeBonusSum = (int) $childFresh->achievements()->sum('stars_bonus');
            $this->assertSame($intStars + $ablStars + $badgeBonusSum, (int) $childFresh->total_stars);

            // Step 8: Verify Parent PIN to exit Child Mode
            $this->withToken($token)->postJson('/api/v1/parent/verify-pin', ['pin' => '1234'])->assertOk();

            // Step 9-10: Parent inspects isolated child summary, generates report, refreshes recommendation
            $summary = $this->withToken($token)
                ->getJson("/api/v1/parent/children/{$child->id}/summary")
                ->assertOk();
            $this->assertEquals($child->id, $summary->json('data.child.id'));
            $this->assertCount(1, $summary->json('data.interest_history'));
            $this->assertCount(1, $summary->json('data.ability_history'));
            $this->assertNotNull($summary->json('data.recommendation'));

            $report = $this->withToken($token)
                ->postJson("/api/v1/parent/children/{$child->id}/reports/generate", ['days' => 30])
                ->assertCreated()
                ->assertJsonPath('data.activities_completed', 2)
                ->assertJsonPath('data.stars_earned', $intStars + $ablStars);
            $this->assertNotEmpty($report->json('data.period_start'));
            $this->assertNotEmpty($report->json('data.period_end'));
            $this->assertNotEmpty($report->json('data.interest_snapshot.calculated_at'));
            $this->assertNotEmpty($report->json('data.ability_snapshot.calculated_at'));
        }

        // Verify Parent Dashboard aggregates all 3 children accurately (6 total completed activities)
        $this->withToken($token)
            ->getJson('/api/v1/parent/dashboard')
            ->assertOk()
            ->assertJsonPath('data.summary.total_children', 3)
            ->assertJsonPath('data.summary.total_activities_completed', 6);
    }

    public function test_recommendation_is_never_generated_without_activity_data(): void
    {
        $rendi = User::where('email', 'ayah.rendi@parent.majorfit.id')->firstOrFail();
        $kira = ChildProfile::where('parent_user_id', $rendi->id)->firstOrFail();

        $summary = $this->actingAs($rendi, 'sanctum')
            ->getJson("/api/v1/parent/children/{$kira->id}/summary")
            ->assertOk();
        $this->assertNull($summary->json('data.recommendation'));

        $this->actingAs($rendi, 'sanctum')
            ->postJson("/api/v1/parent/children/{$kira->id}/recommendations/refresh")
            ->assertStatus(422);
    }

    public function test_empty_activity_and_mid_attempt_question_archive_replacement_cannot_bypass_scoring(): void
    {
        $admin = User::where('email', 'admin@majorfit.id')->firstOrFail();
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Rafi')->firstOrFail();

        // Admin creates activity with 0 active questions -> child MUST get 422 on start
        $emptyAct = $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/sd-activities', [
            'code' => 'SD_EMPTY_QA_12',
            'module_type' => 'ability_challenge',
            'grade_band' => '1-2',
            'title' => 'Aktivitas Kosong QA',
            'kid_title' => 'Aktivitas Kosong',
            'is_active' => true,
        ])->assertCreated()->json('data');

        $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/activities/{$emptyAct['id']}/attempts")
            ->assertStatus(422);

        // Add Q1 and Q2 to the activity
        $q1 = $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/sd-questions', [
            'activity_id' => $emptyAct['id'],
            'skill_domain' => 'NUMERACY',
            'prompt_text' => 'Berapa 1 + 1?',
            'options' => [
                ['option_label' => 'A', 'option_text' => '2', 'is_correct' => true],
                ['option_label' => 'B', 'option_text' => '3', 'is_correct' => false],
            ],
        ])->assertCreated()->json('data');

        $q2 = $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/sd-questions', [
            'activity_id' => $emptyAct['id'],
            'skill_domain' => 'NUMERACY',
            'prompt_text' => 'Berapa 2 + 1?',
            'options' => [
                ['option_label' => 'A', 'option_text' => '3', 'is_correct' => true],
                ['option_label' => 'B', 'option_text' => '4', 'is_correct' => false],
            ],
        ])->assertCreated()->json('data');

        // Child starts and answers Q1 and Q2
        $attId = $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/activities/{$emptyAct['id']}/attempts")
            ->assertCreated()
            ->json('data.id');

        $this->actingAs($nadia, 'sanctum')
            ->putJson("/api/v1/children/{$rafi->id}/attempts/{$attId}/answers", [
                'answers' => [
                    ['question_id' => $q1['id'], 'option_id' => $q1['options'][0]['id']],
                    ['question_id' => $q2['id'], 'option_id' => $q2['options'][0]['id']],
                ],
            ])->assertOk();

        // Admin archives Q1 and adds Q3 (now DB has 2 answers {Q1, Q2} and 2 active questions {Q2, Q3}, Q3 is UNANSWERED!)
        $this->actingAs($admin, 'sanctum')->deleteJson("/api/v1/admin/sd-questions/{$q1['id']}")->assertOk();
        $q3 = $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/sd-questions', [
            'activity_id' => $emptyAct['id'],
            'skill_domain' => 'NUMERACY',
            'prompt_text' => 'Berapa 3 + 1?',
            'options' => [
                ['option_label' => 'A', 'option_text' => '4', 'is_correct' => true],
                ['option_label' => 'B', 'option_text' => '5', 'is_correct' => false],
            ],
        ])->assertCreated()->json('data');

        // Submitting MUST fail with 422 because active Q3 is NOT answered yet!
        $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/attempts/{$attId}/submit")
            ->assertStatus(422);

        // Once Q3 is answered, submit succeeds cleanly with 100%
        $this->actingAs($nadia, 'sanctum')
            ->putJson("/api/v1/children/{$rafi->id}/attempts/{$attId}/answers", [
                'answers' => [['question_id' => $q3['id'], 'option_id' => $q3['options'][0]['id']]],
            ])->assertOk();

        $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/attempts/{$attId}/submit")
            ->assertOk()
            ->assertJsonPath('data.result.overall_score', 100);
    }

    public function test_admin_crud_changes_propagate_to_parent_and_child_and_enforce_platform_settings(): void
    {
        $admin = User::where('email', 'admin@majorfit.id')->firstOrFail();
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Rafi')->firstOrFail();

        // 1. Admin creates, updates, and archives a Parent Guide -> reflected live in /parent/guides
        $guideId = $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/parent-guides', [
            'title' => 'Panduan Integrasi Realtime QA',
            'summary' => 'Ringkasan panduan uji integrasi admin ke orang tua.',
            'content_markdown' => '## Langkah Uji\n1. Pastikan tampil langsung di Parent Dashboard.',
            'target_grade_band' => '1-2',
            'read_time_minutes' => 3,
            'is_published' => true,
        ])->assertCreated()->json('data.id');

        $this->actingAs($nadia, 'sanctum')
            ->getJson('/api/v1/parent/guides?search=Integrasi%20Realtime')
            ->assertOk()
            ->assertJsonPath('data.0.id', $guideId);

        $this->actingAs($admin, 'sanctum')->putJson("/api/v1/admin/parent-guides/{$guideId}", [
            'title' => 'Panduan Integrasi Realtime Diperbarui',
        ])->assertOk();

        $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/parent/guides/{$guideId}")
            ->assertOk()
            ->assertJsonPath('data.title', 'Panduan Integrasi Realtime Diperbarui');

        $this->actingAs($admin, 'sanctum')->deleteJson("/api/v1/admin/parent-guides/{$guideId}")->assertOk();
        $this->actingAs($nadia, 'sanctum')->getJson("/api/v1/parent/guides/{$guideId}")->assertStatus(404);

        // 2. Admin hides a career from Child Mode -> disappears & cannot be favorited
        $career = Career::where('is_kid_visible', true)->where('min_grade_level', 1)->firstOrFail();
        $this->actingAs($admin, 'sanctum')->putJson("/api/v1/admin/careers/{$career->id}", [
            'is_kid_visible' => false,
        ])->assertOk();

        $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/favorite-careers/{$career->id}")
            ->assertStatus(404);

        // 3. Admin disables parent registration -> /auth/register-parent returns 403
        $this->actingAs($admin, 'sanctum')->putJson('/api/v1/admin/settings', [
            'settings' => [['key' => 'allow_parent_registration', 'value' => ['enabled' => false]]],
        ])->assertOk();

        $this->postJson('/api/v1/auth/register-parent', [
            'name' => 'Blocked Parent',
            'email' => 'blocked@example.com',
            'password' => 'StrongPass123!',
            'password_confirmation' => 'StrongPass123!',
            'consent_accepted' => true,
        ])->assertForbidden();

        // 4. Parent settings persist whitelisted keys and ignore unknown keys
        $this->actingAs($nadia, 'sanctum')->putJson('/api/v1/parent/settings', [
            'name' => 'Nadia Kusuma Updated',
            'notification_preferences' => [
                'weekly_summary' => false,
                'activity_completed' => true,
                'new_parent_guides' => false,
                'malicious_key' => true,
            ],
            'privacy_preferences' => [
                'require_pin_to_exit_child_mode' => true,
            ],
        ])->assertOk();

        $savedSettings = $this->actingAs($nadia, 'sanctum')->getJson('/api/v1/parent/settings')->assertOk();
        $savedSettings->assertJsonPath('data.user.name', 'Nadia Kusuma Updated');
        $savedSettings->assertJsonPath('data.parent_profile.notification_preferences.weekly_summary', false);
        $this->assertArrayNotHasKey('malicious_key', $savedSettings->json('data.parent_profile.notification_preferences'));

        // 5. Audit logs API exposes recorded SD actions
        $auditRes = $this->actingAs($admin, 'sanctum')->getJson('/api/v1/admin/audit-logs?action=parent_guide.created')->assertOk();
        $this->assertGreaterThanOrEqual(1, count($auditRes->json('data')));
    }

    public function test_password_change_revokes_other_device_tokens_and_abandoned_attempt_cannot_submit(): void
    {
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Rafi')->firstOrFail();
        $act = SdActivity::where('code', 'SD_KENALI_DIRI_12')->with('questions.options')->firstOrFail();

        $token1 = $nadia->createToken('device-1')->plainTextToken;
        $token2 = $nadia->createToken('device-2')->plainTextToken;

        // Change password on device-1 -> device-2 token MUST be revoked (401)
        $this->withToken($token1)->putJson('/api/v1/profile/password', [
            'current_password' => 'ParentMajorFit123!',
            'password' => 'NewParentPass456!',
            'password_confirmation' => 'NewParentPass456!',
        ])->assertOk();

        $this->app['auth']->forgetGuards();
        $this->withToken($token2)->getJson('/api/v1/auth/me')->assertStatus(401);
        $this->withToken($token1)->getJson('/api/v1/auth/me')->assertOk();

        // Force new attempt abandons old attempt -> old attempt rejects answers & submit with 422
        $oldAttId = $this->withToken($token1)
            ->postJson("/api/v1/children/{$rafi->id}/activities/{$act->id}/attempts")
            ->assertCreated()
            ->json('data.id');

        $newAttId = $this->withToken($token1)
            ->postJson("/api/v1/children/{$rafi->id}/activities/{$act->id}/attempts", ['force_new' => true])
            ->assertCreated()
            ->json('data.id');

        $this->assertNotEquals($oldAttId, $newAttId);
        $firstQ = $act->questions->first();
        $this->withToken($token1)->putJson("/api/v1/children/{$rafi->id}/attempts/{$oldAttId}/answers", [
            'answers' => [['question_id' => $firstQ->id, 'option_id' => $firstQ->options->first()->id]],
        ])->assertStatus(422);
        $this->withToken($token1)->postJson("/api/v1/children/{$rafi->id}/attempts/{$oldAttId}/submit")->assertStatus(422);
    }
}
