<?php

namespace Tests\Feature;

use App\Models\Career;
use App\Models\HomeActivityTemplate;
use App\Models\InterestCategory;
use App\Models\InterestExplorationDomain;
use App\Models\InterestExplorationQuestion;
use App\Models\PersonalityDimension;
use App\Models\PersonalityEducationMaterial;
use App\Models\PersonalityQuestion;
use App\Models\SystemSetting;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Database\Seeders\SdCareersCatalogSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class SdCleanupVerificationTest extends TestCase
{
    use RefreshDatabase;

    private const DROPPED_LEGACY_TABLES = [
        'career_plan_tasks',
        'career_plans',
        'saved_careers',
        'saved_majors',
        'saved_scholarships',
        'scholarship_majors',
        'scholarships',
        'recommendation_items',
        'recommendation_runs',
        'recommendation_configs',
        'assessment_result_details',
        'assessment_results',
        'assessment_answers',
        'assessment_attempts',
        'assessment_options',
        'assessment_questions',
        'assessment_domains',
        'assessments',
        'major_career',
        'major_domain_profiles',
        'study_programs',
        'universities',
        'majors',
        'student_profiles',
    ];

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_all_24_legacy_sma_smk_tables_are_dropped_and_active_sd_catalogs_are_seeded(): void
    {
        foreach (self::DROPPED_LEGACY_TABLES as $table) {
            $this->assertFalse(Schema::hasTable($table), "Tabel legacy {$table} seharusnya sudah dihapus.");
        }

        // Core SD catalogs populated without any dependency on legacy seeders
        $this->assertEquals(6, InterestCategory::count());
        $this->assertEquals(200, Career::where('is_active', true)->where('is_kid_visible', true)->count());
        $this->assertEquals(400, DB::table('career_interest_category')->count());
        $this->assertEquals(560, DB::table('career_interest_exploration_domain')->count());
        $this->assertEquals(42, HomeActivityTemplate::count());
        $this->assertEquals(11, InterestExplorationDomain::count());
        $this->assertEquals(132, InterestExplorationQuestion::count());
        $this->assertEquals(6, PersonalityDimension::count());
        $this->assertEquals(36, PersonalityQuestion::count());
        $this->assertEquals(10, PersonalityEducationMaterial::count());

        // Idempotency check on standalone SD careers seeder (200 careers)
        $this->seed(SdCareersCatalogSeeder::class);
        $this->assertEquals(200, Career::count());
        $this->assertEquals(400, DB::table('career_interest_category')->count());
        $this->assertEquals(560, DB::table('career_interest_exploration_domain')->count());
    }

    public function test_zero_student_users_and_zero_legacy_system_settings_exist(): void
    {
        $this->assertEquals(0, DB::table('users')->where('role', 'student')->count());
        $this->assertGreaterThanOrEqual(1, User::where('role', User::ROLE_ADMIN)->count());
        $this->assertGreaterThanOrEqual(2, User::where('role', User::ROLE_PARENT)->count());

        $legacyKeys = [
            'allow_student_registration',
            'academic_test_default_duration',
            'enable_legacy_sma_modules',
        ];
        foreach ($legacyKeys as $key) {
            $this->assertDatabaseMissing('system_settings', ['key' => $key]);
        }

        $this->assertEquals(6, SystemSetting::count());

        $admin = User::where('role', User::ROLE_ADMIN)->firstOrFail();
        $this->actingAs($admin, 'sanctum')
            ->putJson('/api/v1/admin/settings', [
                'settings' => [
                    ['key' => 'enable_legacy_sma_modules', 'value' => ['enabled' => true]],
                ],
            ])
            ->assertUnprocessable();
    }

    public function test_all_removed_legacy_api_endpoints_return_404(): void
    {
        $admin = User::where('role', User::ROLE_ADMIN)->firstOrFail();
        $parent = User::where('role', User::ROLE_PARENT)->firstOrFail();

        $this->postJson('/api/v1/auth/register', [])->assertNotFound();

        $legacyGetRoutes = [
            '/api/v1/majors',
            '/api/v1/careers',
            '/api/v1/universities',
            '/api/v1/scholarships',
            '/api/v1/student/dashboard',
            '/api/v1/assessments',
            '/api/v1/career-plans',
            '/api/v1/favorites',
            '/api/v1/recommendations/latest',
            '/api/v1/admin/students',
            '/api/v1/admin/assessments',
            '/api/v1/admin/questions',
            '/api/v1/admin/majors',
            '/api/v1/admin/universities',
            '/api/v1/admin/scholarships',
            '/api/v1/admin/recommendation-config',
            '/api/v1/admin/major-profiles',
        ];

        foreach ($legacyGetRoutes as $route) {
            $this->actingAs($admin, 'sanctum')->getJson($route)->assertNotFound();
            $this->actingAs($parent, 'sanctum')->getJson($route)->assertNotFound();
        }
    }

    public function test_profile_endpoint_works_for_parent_and_admin_without_student_profile(): void
    {
        $parent = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();

        $this->actingAs($parent, 'sanctum')
            ->getJson('/api/v1/profile')
            ->assertOk()
            ->assertJsonPath('data.role', 'parent')
            ->assertJsonMissingPath('data.student_profile');

        $this->actingAs($parent, 'sanctum')
            ->putJson('/api/v1/profile', ['name' => 'Nadia Kusuma Putri'])
            ->assertOk()
            ->assertJsonPath('data.name', 'Nadia Kusuma Putri');
    }
}
