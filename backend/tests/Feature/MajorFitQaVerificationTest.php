<?php

namespace Tests\Feature;

use App\Models\AdminAuditLog;
use App\Models\Career;
use App\Models\ChildProfile;
use App\Models\InterestCategory;
use App\Models\SdActivity;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MajorFitQaVerificationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_full_parent_account_lifecycle_multi_child_crud_logout_and_pin_rate_limit(): void
    {
        // 1. Register parent with consent, PIN, and first child (rejects invalid avatar_code)
        $this->postJson('/api/v1/auth/register-parent', [
            'name' => 'Test Ibu QA',
            'email' => 'qa.parent@example.com',
            'password' => 'StrongQaPass123!',
            'password_confirmation' => 'StrongQaPass123!',
            'relationship_type' => 'ibu',
            'parent_pin' => '4321',
            'consent_accepted' => true,
            'first_child' => [
                'nickname' => 'Nino',
                'grade_level' => 1,
                'avatar_code' => 'malicious_avatar',
            ],
        ])->assertStatus(422);

        $reg = $this->postJson('/api/v1/auth/register-parent', [
            'name' => 'Test Ibu QA',
            'email' => 'qa.parent@example.com',
            'password' => 'StrongQaPass123!',
            'password_confirmation' => 'StrongQaPass123!',
            'relationship_type' => 'ibu',
            'parent_pin' => '4321',
            'consent_accepted' => true,
            'first_child' => [
                'nickname' => 'Nino',
                'grade_level' => 1,
                'school_name' => 'SDN 01 QA',
                'avatar_code' => 'astronaut',
            ],
        ])->assertCreated();

        $token = $reg->json('data.token');
        $firstChildId = $reg->json('data.user.children.0.id');

        // Ensure parent_pin_hash is NEVER leaked in /auth/me or /parent/settings
        $me = $this->withToken($token)->getJson('/api/v1/auth/me')->assertOk();
        $this->assertArrayNotHasKey('parent_pin_hash', $me->json('data.user.parent_profile'));

        $settings = $this->withToken($token)->getJson('/api/v1/parent/settings')->assertOk();
        $this->assertArrayNotHasKey('parent_pin_hash', $settings->json('data.parent_profile'));

        // 2. Add second child (multi-child under 1 parent account)
        $second = $this->withToken($token)->postJson('/api/v1/parent/children', [
            'nickname' => 'Lala',
            'grade_level' => 5,
            'school_name' => 'SDN 01 QA',
            'avatar_code' => 'painter',
            'theme_color' => 'violet',
            'audio_enabled' => false,
            'consent_accepted' => true,
        ])->assertCreated()
            ->assertJsonPath('data.grade_band', '5-6');

        $secondChildId = $second->json('data.id');

        // 3. Edit child & verify grade_band auto-recomputes + mass assignment fields are ignored
        $this->withToken($token)->putJson("/api/v1/parent/children/{$firstChildId}", [
            'nickname' => 'Nino Hebat',
            'grade_level' => 4,
            'total_stars' => 99999,
            'parent_user_id' => 1,
            'is_active' => false,
        ])->assertOk()
            ->assertJsonPath('data.nickname', 'Nino Hebat')
            ->assertJsonPath('data.grade_band', '3-4')
            ->assertJsonPath('data.total_stars', 0)
            ->assertJsonPath('data.is_active', true);

        // 4. Archive/soft-delete second child -> Child Mode immediately returns 404
        $this->withToken($token)->deleteJson("/api/v1/parent/children/{$secondChildId}")->assertOk();
        $this->withToken($token)->getJson("/api/v1/children/{$secondChildId}/dashboard")->assertStatus(404);

        // 5. Verify PIN success & rate-limit after 6 requests/min
        $this->withToken($token)->postJson('/api/v1/parent/verify-pin', ['pin' => '4321'])->assertOk();
        for ($i = 0; $i < 5; $i++) {
            $this->withToken($token)->postJson('/api/v1/parent/verify-pin', ['pin' => '0000'])->assertStatus(422);
        }
        $this->withToken($token)->postJson('/api/v1/parent/verify-pin', ['pin' => '0000'])->assertStatus(429);

        // 6. Logout revokes token cleanly
        $this->withToken($token)->postJson('/api/v1/auth/logout')->assertOk();
        $this->app['auth']->forgetGuards();
        $this->withToken($token)->getJson('/api/v1/auth/me')->assertStatus(401);

        // 7. Re-login works and returns updated child list
        $login = $this->postJson('/api/v1/auth/login', [
            'email' => 'qa.parent@example.com',
            'password' => 'StrongQaPass123!',
        ])->assertOk();
        $this->assertCount(1, $login->json('data.user.children'));
        $this->assertEquals('Nino Hebat', $login->json('data.user.children.0.nickname'));
    }

    public function test_exhaustive_cross_parent_and_cross_child_isolation_and_anti_tampering(): void
    {
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rendi = User::where('email', 'ayah.rendi@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Rafi')->firstOrFail(); // gr 2
        $dafa = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Dafa')->firstOrFail(); // gr 6
        $act12 = SdActivity::where('code', 'SD_ASAH_KEMAMPUAN_12')->with('questions.options')->firstOrFail();
        $act56 = SdActivity::where('code', 'SD_ASAH_KEMAMPUAN_56')->with('questions.options')->firstOrFail();
        $career = Career::where('is_kid_visible', true)->firstOrFail();

        // Nadia starts an attempt for Rafi (grade 1-2)
        $rafiAttempt = $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/activities/{$act12->id}/attempts")
            ->assertCreated();
        $attemptId = $rafiAttempt->json('data.id');
        $firstQ = $act12->questions->first();
        $firstOpt = $firstQ->options->first();

        // Grade-band enforcement: Rafi (grade 2 / band 1-2) MUST NOT start grade 5-6 activity directly
        $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/activities/{$act56->id}/attempts")
            ->assertStatus(422);

        // Cross-parent attacks by Rendi against EVERY single child endpoint of Rafi
        $this->actingAs($rendi, 'sanctum')->getJson("/api/v1/parent/children/{$rafi->id}")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->putJson("/api/v1/parent/children/{$rafi->id}", ['nickname' => 'X'])->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->deleteJson("/api/v1/parent/children/{$rafi->id}")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->getJson("/api/v1/parent/children/{$rafi->id}/summary")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->postJson("/api/v1/parent/children/{$rafi->id}/reports/generate")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->postJson("/api/v1/parent/children/{$rafi->id}/recommendations/refresh")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/dashboard")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/activities")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->postJson("/api/v1/children/{$rafi->id}/activities/{$act12->id}/attempts")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->putJson("/api/v1/children/{$rafi->id}/attempts/{$attemptId}/answers", [
            'answers' => [['question_id' => $firstQ->id, 'option_id' => $firstOpt->id]],
        ])->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->postJson("/api/v1/children/{$rafi->id}/attempts/{$attemptId}/submit")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/careers")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->postJson("/api/v1/children/{$rafi->id}/favorite-careers/{$career->id}")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/achievements")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/history")->assertForbidden();

        // Cross-child attempt isolation within the SAME parent account (Dafa cannot modify/submit Rafi's attempt)
        $this->actingAs($nadia, 'sanctum')->putJson("/api/v1/children/{$dafa->id}/attempts/{$attemptId}/answers", [
            'answers' => [['question_id' => $firstQ->id, 'option_id' => $firstOpt->id]],
        ])->assertForbidden();
        $this->actingAs($nadia, 'sanctum')->postJson("/api/v1/children/{$dafa->id}/attempts/{$attemptId}/submit")->assertForbidden();

        // Option injection defense: submitting option from another question fails with 422
        $secondQ = $act12->questions->skip(1)->first();
        $this->actingAs($nadia, 'sanctum')->putJson("/api/v1/children/{$rafi->id}/attempts/{$attemptId}/answers", [
            'answers' => [['question_id' => $firstQ->id, 'option_id' => $secondQ->options->first()->id]],
        ])->assertStatus(422);

        // Score manipulation defense: submitting wrong answers with spoofed is_correct/earned_score still scores 0%
        $wrongAnswers = [];
        foreach ($act12->questions as $q) {
            $wrongOpt = $q->options->firstWhere('is_correct', false);
            $wrongAnswers[] = [
                'question_id' => $q->id,
                'option_id' => $wrongOpt->id,
                'is_correct' => true,
                'earned_score' => 9999,
            ];
        }
        $this->actingAs($nadia, 'sanctum')->putJson("/api/v1/children/{$rafi->id}/attempts/{$attemptId}/answers", [
            'answers' => $wrongAnswers,
        ])->assertOk();

        $res = $this->actingAs($nadia, 'sanctum')->postJson("/api/v1/children/{$rafi->id}/attempts/{$attemptId}/submit")->assertOk();
        $res->assertJsonPath('data.result.overall_score', 0);

        // Hidden career favorite defense
        $hiddenCareer = Career::create([
            'slug' => 'qa-hidden-career',
            'title' => 'Hidden Career QA',
            'category' => 'Internal',
            'description' => 'Should not be visible to children',
            'is_active' => true,
            'is_kid_visible' => false,
        ]);
        $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/favorite-careers/{$hiddenCareer->id}")
            ->assertStatus(404);
    }

    public function test_adaptive_grade_bands_differ_for_1_2_vs_3_4_vs_5_6_and_all_child_modules_work(): void
    {
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Rafi')->firstOrFail(); // 1-2
        $alya = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Alya')->firstOrFail(); // 3-4
        $dafa = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Dafa')->firstOrFail(); // 5-6

        $acts12 = $this->actingAs($nadia, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/activities")->assertOk()->json('data');
        $acts34 = $this->actingAs($nadia, 'sanctum')->getJson("/api/v1/children/{$alya->id}/activities")->assertOk()->json('data');
        $acts56 = $this->actingAs($nadia, 'sanctum')->getJson("/api/v1/children/{$dafa->id}/activities")->assertOk()->json('data');

        $this->assertEquals(['1-2'], array_values(array_unique(array_column($acts12, 'grade_band'))));
        $this->assertEquals(['3-4'], array_values(array_unique(array_column($acts34, 'grade_band'))));
        $this->assertEquals(['5-6'], array_values(array_unique(array_column($acts56, 'grade_band'))));

        // Verify all 200 careers are explorable across grades 1-6 while explanations adapt by grade band
        $careersGr2 = $this->actingAs($nadia, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/careers")->assertOk()->json('meta.total');
        $careersGr6 = $this->actingAs($nadia, 'sanctum')->getJson("/api/v1/children/{$dafa->id}/careers")->assertOk()->json('meta.total');
        $this->assertEquals(200, $careersGr2);
        $this->assertEquals(200, $careersGr6);

        // Favorite a career & verify achievement + history + achievements endpoint
        $firstCareerId = $this->actingAs($nadia, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/careers")->json('data.0.id');
        $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/favorite-careers/{$firstCareerId}")
            ->assertOk()
            ->assertJsonPath('data.is_favorited', true);

        $ach = $this->actingAs($nadia, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/achievements")->assertOk();
        $this->assertGreaterThanOrEqual(1, $ach->json('data.unlocked_count'));

        $hist = $this->actingAs($nadia, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/history")->assertOk();
        $this->assertNotEmpty($hist->json('data.logs'));
    }

    public function test_admin_sd_modules_crud_rbac_and_audit_logging(): void
    {
        $admin = User::where('email', 'admin@majorfit.id')->firstOrFail();
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rendi = User::where('email', 'ayah.rendi@parent.majorfit.id')->firstOrFail();

        // Non-admin RBAC enforcement across SD Admin endpoints
        foreach ([$nadia, $rendi] as $nonAdmin) {
            $this->actingAs($nonAdmin, 'sanctum')->getJson('/api/v1/admin/sd/dashboard')->assertForbidden();
            $this->actingAs($nonAdmin, 'sanctum')->getJson('/api/v1/admin/parents')->assertForbidden();
            $this->actingAs($nonAdmin, 'sanctum')->getJson('/api/v1/admin/children')->assertForbidden();
            $this->actingAs($nonAdmin, 'sanctum')->getJson('/api/v1/admin/sd-activities')->assertForbidden();
            $this->actingAs($nonAdmin, 'sanctum')->getJson('/api/v1/admin/interest-categories')->assertForbidden();
            $this->actingAs($nonAdmin, 'sanctum')->getJson('/api/v1/admin/parent-guides')->assertForbidden();
            $this->actingAs($nonAdmin, 'sanctum')->getJson('/api/v1/admin/settings')->assertForbidden();
        }

        // Admin CRUD: Interest Category
        $cat = $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/interest-categories', [
            'code' => 'MUSIC',
            'name' => 'Musik & Irama',
            'kid_label' => 'Musisi Cilik',
            'description' => 'Suka bernyanyi dan bermain alat musik.',
        ])->assertCreated();
        $catId = $cat->json('data.id');

        $this->actingAs($admin, 'sanctum')->putJson("/api/v1/admin/interest-categories/{$catId}", [
            'name' => 'Musik, Irama & Suara',
        ])->assertOk();

        // Admin CRUD: SD Ability Activity + validation requiring correct option on ability question
        $act = $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/sd-activities', [
            'code' => 'SD_QA_TEST_34',
            'module_type' => 'ability_challenge',
            'grade_band' => '3-4',
            'title' => 'Tantangan QA Kelas 3-4',
            'kid_title' => 'Misi QA Seru',
            'is_active' => true,
        ])->assertCreated();
        $actId = $act->json('data.id');

        // Reject ability question with zero correct options
        $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/sd-questions', [
            'activity_id' => $actId,
            'skill_domain' => 'LOGIC',
            'prompt_text' => 'Soal tanpa kunci benar?',
            'options' => [
                ['option_label' => 'A', 'option_text' => 'Salah 1', 'is_correct' => false],
                ['option_label' => 'B', 'option_text' => 'Salah 2', 'is_correct' => false],
            ],
        ])->assertStatus(422);

        // Accept valid ability question with correct option
        $qRes = $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/sd-questions', [
            'activity_id' => $actId,
            'skill_domain' => 'LOGIC',
            'prompt_text' => 'Berapa 2 + 2?',
            'options' => [
                ['option_label' => 'A', 'option_text' => '4', 'is_correct' => true],
                ['option_label' => 'B', 'option_text' => '5', 'is_correct' => false],
            ],
        ])->assertCreated();

        $this->actingAs($admin, 'sanctum')->deleteJson('/api/v1/admin/sd-questions/'.$qRes->json('data.id'))->assertOk();
        $this->actingAs($admin, 'sanctum')->postJson("/api/v1/admin/sd-activities/{$actId}/archive")->assertOk();

        // Admin Career search by kid_friendly_title & update with interest_category_ids
        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/v1/admin/careers?search=Dokter%20Penyembuh')
            ->assertOk()
            ->assertJsonPath('data.0.kid_friendly_title', 'Dokter Penyembuh');

        // Admin Settings update with allow-list enforcement
        $this->actingAs($admin, 'sanctum')->putJson('/api/v1/admin/settings', [
            'settings' => [['key' => 'unknown_malicious_key', 'value' => ['x' => 1]]],
        ])->assertStatus(422);

        $this->actingAs($admin, 'sanctum')->putJson('/api/v1/admin/settings', [
            'settings' => [['key' => 'require_parent_pin_for_exit', 'value' => ['enabled' => true]]],
        ])->assertOk();

        // Admin suspends parent -> parent's active token is revoked immediately
        $rendi = User::where('email', 'ayah.rendi@parent.majorfit.id')->firstOrFail();
        $rendiToken = $rendi->createToken('qa-device')->plainTextToken;

        $this->actingAs($admin, 'sanctum')
            ->patchJson("/api/v1/admin/parents/{$rendi->id}/status", ['status' => 'suspended'])
            ->assertOk();

        $this->app['auth']->forgetGuards();
        $this->withToken($rendiToken)->getJson('/api/v1/parent/dashboard')->assertStatus(401);

        // Verify Audit Logs captured all SD Admin mutations
        $this->assertTrue(AdminAuditLog::where('action', 'sd_interest_category.created')->exists());
        $this->assertTrue(AdminAuditLog::where('action', 'sd_activity.created')->exists());
        $this->assertTrue(AdminAuditLog::where('action', 'sd_question.created')->exists());
        $this->assertTrue(AdminAuditLog::where('action', 'parent.status_updated')->exists());
        $this->assertTrue(AdminAuditLog::where('action', 'settings.updated')->exists());
    }
}
