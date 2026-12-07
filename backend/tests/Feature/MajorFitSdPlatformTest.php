<?php

namespace Tests\Feature;

use App\Models\ChildProfile;
use App\Models\SdActivity;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MajorFitSdPlatformTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_parent_registration_creates_parent_role_consent_and_first_child_ignoring_role_escalation(): void
    {
        $res = $this->postJson('/api/v1/auth/register-parent', [
            'name' => 'Sari Wulandari',
            'email' => 'sari.parent@example.com',
            'password' => 'ParentPass123!',
            'password_confirmation' => 'ParentPass123!',
            'role' => 'admin', // Malicious role escalation attempt
            'relationship_type' => 'ibu',
            'parent_pin' => '2468',
            'consent_accepted' => true,
            'first_child' => [
                'nickname' => 'Bintang',
                'grade_level' => 2,
                'school_name' => 'SDN 03 Surabaya',
                'avatar_code' => 'astronaut',
            ],
        ]);

        $res->assertCreated()
            ->assertJsonPath('data.user.role', 'parent')
            ->assertJsonPath('data.redirect_path', '/parent/dashboard')
            ->assertJsonPath('data.user.parent_profile.has_pin', true)
            ->assertJsonPath('data.user.children.0.nickname', 'Bintang')
            ->assertJsonPath('data.user.children.0.grade_band', '1-2');

        $this->assertDatabaseHas('parental_consents', ['consent_type' => 'account_terms']);
        $this->assertDatabaseHas('parental_consents', ['consent_type' => 'child_data_processing']);
    }

    public function test_strict_cross_parent_child_isolation_blocks_unauthorized_access(): void
    {
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rendi = User::where('email', 'ayah.rendi@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Rafi')->firstOrFail();
        $act = SdActivity::where('code', 'SD_KENALI_DIRI_12')->firstOrFail();

        // Rendi MUST NOT access, edit, delete, or run Child Mode for Nadia's child Rafi
        $this->actingAs($rendi, 'sanctum')->getJson("/api/v1/parent/children/{$rafi->id}")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->putJson("/api/v1/parent/children/{$rafi->id}", ['nickname' => 'Hacked'])->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->deleteJson("/api/v1/parent/children/{$rafi->id}")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->getJson("/api/v1/parent/children/{$rafi->id}/summary")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/dashboard")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->postJson("/api/v1/children/{$rafi->id}/activities/{$act->id}/attempts")->assertForbidden();

        // Nadia CAN access her own child Rafi
        $this->actingAs($nadia, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/dashboard")->assertOk();
    }

    public function test_child_mode_hides_answer_keys_scores_on_server_awards_badges_and_prevents_double_submit(): void
    {
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Rafi')->firstOrFail();

        $interestAct = SdActivity::where('code', 'SD_KENALI_DIRI_12')->with('questions.options')->firstOrFail();
        $abilityAct = SdActivity::where('code', 'SD_ASAH_KEMAMPUAN_12')->with('questions.options')->firstOrFail();

        // Start ability challenge & verify answer keys are NEVER exposed
        $startAbl = $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/activities/{$abilityAct->id}/attempts")
            ->assertCreated();

        $questionsPayload = $startAbl->json('data.questions');
        $this->assertNotEmpty($questionsPayload);
        foreach ($questionsPayload as $q) {
            foreach ($q['options'] as $opt) {
                $this->assertArrayNotHasKey('is_correct', $opt);
                $this->assertArrayNotHasKey('score_value', $opt);
                $this->assertArrayNotHasKey('mapped_interest_category_id', $opt);
            }
        }

        // Answer all ability questions correctly
        $ablAttemptId = $startAbl->json('data.id');
        $ablAnswers = [];
        foreach ($abilityAct->questions as $q) {
            $correctOpt = $q->options->firstWhere('is_correct', true);
            $ablAnswers[] = ['question_id' => $q->id, 'option_id' => $correctOpt->id];
        }

        $this->actingAs($nadia, 'sanctum')
            ->putJson("/api/v1/children/{$rafi->id}/attempts/{$ablAttemptId}/answers", [
                'current_question_index' => 5,
                'answers' => $ablAnswers,
            ])
            ->assertOk();

        $submitAbl = $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/attempts/{$ablAttemptId}/submit")
            ->assertOk();

        $submitAbl->assertJsonPath('data.result.overall_score', 100);
        $this->assertGreaterThan(0, $submitAbl->json('data.child_total_stars'));
        $this->assertNotEmpty($submitAbl->json('data.new_achievements'));

        // Duplicate submit MUST fail cleanly with 422
        $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/attempts/{$ablAttemptId}/submit")
            ->assertStatus(422);

        // Complete Interest Exploration
        $startInt = $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/activities/{$interestAct->id}/attempts")
            ->assertCreated();
        $intAttemptId = $startInt->json('data.id');

        $intAnswers = [];
        foreach ($interestAct->questions as $q) {
            $intAnswers[] = ['question_id' => $q->id, 'option_id' => $q->options->first()->id];
        }

        $this->actingAs($nadia, 'sanctum')
            ->putJson("/api/v1/children/{$rafi->id}/attempts/{$intAttemptId}/answers", ['answers' => $intAnswers])
            ->assertOk();

        $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/attempts/{$intAttemptId}/submit")
            ->assertOk();

        // Parent generates periodic progress report and inspects child summary
        $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/parent/children/{$rafi->id}/reports/generate", ['days' => 30])
            ->assertCreated()
            ->assertJsonPath('data.activities_completed', 2);

        $summary = $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/parent/children/{$rafi->id}/summary")
            ->assertOk();

        $this->assertNotNull($summary->json('data.latest_interest'));
        $this->assertNotNull($summary->json('data.latest_ability'));
        $this->assertNotNull($summary->json('data.recommendation'));
        $this->assertCount(1, $summary->json('data.reports'));
    }

    public function test_parent_pin_verification_and_admin_sd_rbac_and_crud(): void
    {
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $admin = User::where('email', 'admin@majorfit.id')->firstOrFail();

        // Parent PIN verification
        $this->actingAs($nadia, 'sanctum')->postJson('/api/v1/parent/verify-pin', ['pin' => '9999'])->assertStatus(422);
        $this->actingAs($nadia, 'sanctum')->postJson('/api/v1/parent/verify-pin', ['pin' => '1234'])->assertOk();

        // Parent blocked from Admin SD endpoints
        $this->actingAs($nadia, 'sanctum')->getJson('/api/v1/admin/sd/dashboard')->assertForbidden();
        $this->actingAs($nadia, 'sanctum')->getJson('/api/v1/admin/parents')->assertForbidden();

        // Admin accesses SD dashboard, parents, children, and creates a parent guide
        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/v1/admin/sd/dashboard')
            ->assertOk()
            ->assertJsonPath('data.kpis.total_parents', 2)
            ->assertJsonPath('data.kpis.total_children', 4);

        $this->actingAs($admin, 'sanctum')
            ->postJson('/api/v1/admin/parent-guides', [
                'title' => 'Tips Mendampingi Anak Belajar Sains di Akhir Pekan',
                'summary' => 'Ide eksperimen sederhana untuk menumbuhkan rasa ingin tahu anak SD.',
                'content_markdown' => '## Eksperimen Seru\nLakukan percobaan air, cahaya, dan tanaman bersama anak di rumah dengan bahan aman.',
                'target_grade_band' => '1-2',
                'read_time_minutes' => 4,
            ])
            ->assertCreated();
    }
}
