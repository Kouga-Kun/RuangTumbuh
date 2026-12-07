<?php

namespace Tests\Feature;

use App\Models\Career;
use App\Models\ChildProfile;
use App\Models\InterestCategory;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class DataIsolationAndAdminCrudTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_parent_cannot_access_or_modify_another_familys_child_data(): void
    {
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rendi = User::where('email', 'ayah.rendi@parent.majorfit.id')->firstOrFail();

        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->firstOrFail();

        // Ayah Rendi cannot view, update, delete, or enter Child Mode for Ibu Nadia's child
        $this->actingAs($rendi, 'sanctum')
            ->getJson("/api/v1/parent/children/{$rafi->id}")
            ->assertForbidden();

        $this->actingAs($rendi, 'sanctum')
            ->putJson("/api/v1/parent/children/{$rafi->id}", ['nickname' => 'Hijacked'])
            ->assertForbidden();

        $this->actingAs($rendi, 'sanctum')
            ->deleteJson("/api/v1/parent/children/{$rafi->id}")
            ->assertForbidden();

        $this->actingAs($rendi, 'sanctum')
            ->getJson("/api/v1/parent/children/{$rafi->id}/summary")
            ->assertForbidden();

        $this->actingAs($rendi, 'sanctum')
            ->getJson("/api/v1/parent/children/{$rafi->id}/home-activities")
            ->assertForbidden();

        $this->actingAs($rendi, 'sanctum')
            ->getJson("/api/v1/children/{$rafi->id}/dashboard")
            ->assertForbidden();

        $this->actingAs($rendi, 'sanctum')
            ->getJson("/api/v1/children/{$rafi->id}/careers")
            ->assertForbidden();
    }

    public function test_admin_sd_crud_analytics_and_audit_logging_work_end_to_end(): void
    {
        $admin = User::where('email', 'admin@majorfit.id')->firstOrFail();
        $rendi = User::where('email', 'ayah.rendi@parent.majorfit.id')->firstOrFail();
        $natureCat = InterestCategory::where('code', 'NATURE')->firstOrFail();

        // Both /admin/dashboard and /admin/analytics return pure SD DB statistics
        $dash = $this->actingAs($admin, 'sanctum')
            ->getJson('/api/v1/admin/dashboard?period=30d')
            ->assertOk();

        $this->assertEquals(2, $dash->json('data.kpis.total_parents'));
        $this->assertGreaterThanOrEqual(4, $dash->json('data.kpis.total_children'));
        $this->assertEquals(200, $dash->json('data.kpis.kid_visible_careers'));
        $this->assertEquals(132, $dash->json('data.kpis.interest_132_questions'));
        $this->assertEquals(36, $dash->json('data.kpis.personality_questions'));
        $this->assertEquals(42, $dash->json('data.kpis.home_activity_templates'));

        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/v1/admin/analytics?period=all')
            ->assertOk()
            ->assertJsonPath('data.kpis.total_parents', 2);

        // Admin creates, filters, updates, and archives an SD Career linked to InterestCategory (no legacy majors)
        $careerRes = $this->actingAs($admin, 'sanctum')
            ->postJson('/api/v1/admin/careers', [
                'title' => 'Konservator Padang Lamun',
                'kid_friendly_title' => 'Penjaga Padang Lamun Laut',
                'category' => 'Alam dan Lingkungan',
                'description' => 'Meneliti dan menjaga kesehatan padang lamun di pesisir Indonesia.',
                'kid_friendly_description' => 'Menyelam seru sambil membantu dugong dan ikan kecil tetap punya rumah!',
                'min_grade_level' => 2,
                'is_kid_visible' => true,
                'interest_category_ids' => [$natureCat->id],
            ])
            ->assertCreated()
            ->assertJsonMissingPath('data.majors');

        $careerId = $careerRes->json('data.id');

        $this->actingAs($admin, 'sanctum')
            ->getJson("/api/v1/admin/careers?interest_category_id={$natureCat->id}&search=Lamun")
            ->assertOk()
            ->assertJsonPath('meta.total', 1);

        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/v1/admin/careers/{$careerId}", [
                'kid_friendly_title' => 'Sahabat Padang Lamun',
                'min_grade_level' => 1,
            ])
            ->assertOk()
            ->assertJsonPath('data.kid_friendly_title', 'Sahabat Padang Lamun');

        // Admin suspends and reactivates a parent account
        $this->actingAs($admin, 'sanctum')
            ->patchJson("/api/v1/admin/parents/{$rendi->id}/status", ['status' => 'suspended'])
            ->assertOk();

        $this->postJson('/api/v1/auth/login', [
            'email' => 'ayah.rendi@parent.majorfit.id',
            'password' => 'ParentMajorFit123!',
        ])->assertForbidden();

        $this->actingAs($admin, 'sanctum')
            ->patchJson("/api/v1/admin/parents/{$rendi->id}/status", ['status' => 'active'])
            ->assertOk();

        // Admin archives the test career (soft delete)
        $this->actingAs($admin, 'sanctum')
            ->deleteJson("/api/v1/admin/careers/{$careerId}")
            ->assertOk();
        $this->assertSoftDeleted(Career::class, ['id' => $careerId]);

        // Audit logs captured all admin actions
        $logs = $this->actingAs($admin, 'sanctum')
            ->getJson('/api/v1/admin/audit-logs')
            ->assertOk();

        $this->assertGreaterThanOrEqual(5, $logs->json('meta.total'));
    }
}
