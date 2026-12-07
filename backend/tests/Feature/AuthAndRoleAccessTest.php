<?php

namespace Tests\Feature;

use App\Models\ChildProfile;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class AuthAndRoleAccessTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_parent_registration_ignores_role_from_payload_and_assigns_parent(): void
    {
        $response = $this->postJson('/api/v1/auth/register-parent', [
            'name' => 'Rina Kartika',
            'email' => 'rina.kartika@parent.majorfit.id',
            'password' => 'Password123!',
            'password_confirmation' => 'Password123!',
            'role' => 'admin', // Malicious attempt to escalate role
            'relationship_type' => 'ibu',
            'consent_accepted' => true,
            'first_child' => [
                'nickname' => 'Kiko',
                'grade_level' => 3,
                'school_name' => 'SD Negeri 1 Surabaya',
            ],
        ]);

        $response->assertCreated()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.role', 'parent')
            ->assertJsonPath('data.redirect_path', '/parent/dashboard')
            ->assertJsonMissingPath('data.user.student_profile');

        $this->assertDatabaseHas('users', [
            'email' => 'rina.kartika@parent.majorfit.id',
            'role' => 'parent',
        ]);
    }

    public function test_legacy_student_registration_endpoint_is_removed(): void
    {
        $this->postJson('/api/v1/auth/register', [
            'name' => 'Legacy Siswa',
            'email' => 'legacy@example.com',
            'password' => 'Password123!',
            'password_confirmation' => 'Password123!',
        ])->assertNotFound();
    }

    public function test_single_login_redirects_parent_and_admin_to_distinct_dashboards(): void
    {
        $parentLogin = $this->postJson('/api/v1/auth/login', [
            'email' => 'ibu.nadia@parent.majorfit.id',
            'password' => 'ParentMajorFit123!',
        ]);

        $parentLogin->assertOk()
            ->assertJsonPath('data.user.role', 'parent')
            ->assertJsonPath('data.redirect_path', '/parent/dashboard')
            ->assertJsonMissingPath('data.user.student_profile');

        $adminLogin = $this->postJson('/api/v1/auth/login', [
            'email' => 'admin@majorfit.id',
            'password' => 'AdminMajorFit123!',
        ]);

        $adminLogin->assertOk()
            ->assertJsonPath('data.user.role', 'admin')
            ->assertJsonPath('data.redirect_path', '/admin/dashboard');

        $this->assertDatabaseHas('admin_audit_logs', [
            'action' => 'admin.login',
        ]);
    }

    public function test_login_rejects_unsupported_legacy_role_with_403(): void
    {
        DB::table('users')->insert([
            'name' => 'Legacy Account',
            'email' => 'legacy.role@example.com',
            'password' => Hash::make('LegacyPass123!'),
            'role' => 'student',
            'status' => 'active',
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        $this->postJson('/api/v1/auth/login', [
            'email' => 'legacy.role@example.com',
            'password' => 'LegacyPass123!',
        ])->assertForbidden();
    }

    public function test_unauthenticated_requests_return_401(): void
    {
        $this->getJson('/api/v1/parent/dashboard')->assertUnauthorized();
        $this->getJson('/api/v1/admin/dashboard')->assertUnauthorized();
        $this->getJson('/api/v1/admin/sd/dashboard')->assertUnauthorized();
        $this->getJson('/api/v1/auth/me')->assertUnauthorized();
    }

    public function test_strict_rbac_separates_parent_and_admin_endpoints(): void
    {
        $parent = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $admin = User::where('email', 'admin@majorfit.id')->firstOrFail();
        $child = ChildProfile::where('parent_user_id', $parent->id)->firstOrFail();

        // Parent cannot access Admin endpoints
        $this->actingAs($parent, 'sanctum')->getJson('/api/v1/admin/dashboard')->assertForbidden();
        $this->actingAs($parent, 'sanctum')->getJson('/api/v1/admin/sd/dashboard')->assertForbidden();
        $this->actingAs($parent, 'sanctum')->getJson('/api/v1/admin/parents')->assertForbidden();
        $this->actingAs($parent, 'sanctum')->getJson('/api/v1/admin/settings')->assertForbidden();

        // Admin cannot access Parent or Child Mode endpoints
        $this->actingAs($admin, 'sanctum')->getJson('/api/v1/parent/dashboard')->assertForbidden();
        $this->actingAs($admin, 'sanctum')->getJson("/api/v1/children/{$child->id}/dashboard")->assertForbidden();
    }

    public function test_logout_revokes_token_and_blocks_private_routes(): void
    {
        $login = $this->postJson('/api/v1/auth/login', [
            'email' => 'ibu.nadia@parent.majorfit.id',
            'password' => 'ParentMajorFit123!',
        ])->assertOk();

        $token = $login->json('data.token');

        $this->withHeader('Authorization', "Bearer {$token}")
            ->getJson('/api/v1/auth/me')
            ->assertOk();

        $this->withHeader('Authorization', "Bearer {$token}")
            ->postJson('/api/v1/auth/logout')
            ->assertOk();

        // Clear cached auth guard state within the same test process
        $this->app['auth']->forgetGuards();

        $this->withHeader('Authorization', "Bearer {$token}")
            ->getJson('/api/v1/auth/me')
            ->assertUnauthorized();
    }

    public function test_forgot_and_reset_password_flow_for_parent(): void
    {
        $forgot = $this->postJson('/api/v1/auth/forgot-password', [
            'email' => 'ayah.rendi@parent.majorfit.id',
        ])->assertOk();

        $token = $forgot->json('data.dev_reset_token');
        $this->assertNotEmpty($token);

        $this->postJson('/api/v1/auth/reset-password', [
            'email' => 'ayah.rendi@parent.majorfit.id',
            'token' => $token,
            'password' => 'NewSecret123!',
            'password_confirmation' => 'NewSecret123!',
        ])->assertOk();

        $this->postJson('/api/v1/auth/login', [
            'email' => 'ayah.rendi@parent.majorfit.id',
            'password' => 'NewSecret123!',
        ])->assertOk();
    }
}
