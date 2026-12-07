<?php

namespace Tests\Feature;

use App\Models\Career;
use App\Models\ChildActivityResult;
use App\Models\ChildActivityResultDetail;
use App\Models\ChildProfile;
use App\Models\InterestExplorationDomain;
use App\Models\InterestExplorationDomainScore;
use App\Models\InterestExplorationSession;
use App\Models\SdActivity;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Database\Seeders\SdCareersCatalogSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class CareerCatalog200AndRecommendationsTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_catalog_has_exact_200_unique_active_rich_careers_mapped_to_11_domains_and_idempotent_seeder(): void
    {
        $this->assertEquals(200, Career::count());
        $this->assertEquals(200, Career::where('is_active', true)->where('is_kid_visible', true)->count());
        $this->assertEquals(108, Career::where('catalog_batch', 'core_108')->count());
        $this->assertEquals(92, Career::where('catalog_batch', 'expansion_92')->count());

        // Zero duplicate slugs, titles, or kid_friendly_titles
        $slugs = Career::pluck('slug')->all();
        $this->assertCount(200, array_unique($slugs));

        $titles = Career::pluck('title')->map(static fn ($t) => mb_strtolower(trim((string) $t)))->all();
        $this->assertCount(200, array_unique($titles));

        $kidTitles = Career::pluck('kid_friendly_title')->map(static fn ($t) => mb_strtolower(trim((string) $t)))->all();
        $this->assertCount(200, array_unique($kidTitles));

        // All 14 standard categories are populated
        $cats = Career::distinct()->pluck('category')->all();
        $this->assertCount(14, $cats);
        foreach (Career::STANDARD_CATEGORIES as $stdCat) {
            $this->assertContains($stdCat, $cats, "Kategori {$stdCat} harus memiliki profesi.");
        }

        // All 200 mapped to 11 interest_exploration_domains and 6 interest_categories
        $mapped11 = Career::whereHas('interestExplorationDomains')->count();
        $this->assertEquals(200, $mapped11);
        $this->assertEquals(560, DB::table('career_interest_exploration_domain')->count());
        $this->assertEquals(400, DB::table('career_interest_category')->count());

        // Spot-check no generic placeholder descriptions and every career has rich fields
        $this->assertEquals(0, Career::where('kid_friendly_description', 'like', 'Profesi di bidang %')->count());
        $this->assertEquals(0, Career::whereNull('short_description')->count());
        $this->assertEquals(0, Career::whereNull('exploration_activities')->count());
        $this->assertEquals(0, Career::whereNull('grade_band_content')->count());

        // Key old and new professions exist
        foreach (['dokter-umum', 'arsitek-profesional', 'software-engineer', 'astronom-ahli-antariksa', 'dokter-hewan', 'koki-juru-masak', 'pemadam-kebakaran', 'atlet-bulu-tangkis', 'arkeolog-peneliti-situs'] as $slug) {
            $this->assertDatabaseHas('careers', ['slug' => $slug, 'is_active' => true, 'is_kid_visible' => true]);
        }

        // Re-running seeder preserves exact IDs and produces zero duplicates
        $dokterId = Career::where('slug', 'dokter-umum')->value('id');
        $this->seed(SdCareersCatalogSeeder::class);
        $this->assertEquals(200, Career::count());
        $this->assertEquals(560, DB::table('career_interest_exploration_domain')->count());
        $this->assertEquals($dokterId, Career::where('slug', 'dokter-umum')->value('id'));
    }

    public function test_grade_band_content_adapts_for_grade_1_grade_3_and_grade_6_without_hiding_careers(): void
    {
        $parent = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();

        $grade1 = ChildProfile::create([
            'parent_user_id' => $parent->id,
            'nickname' => 'Kiki',
            'grade_level' => 1,
            'grade_band' => '1-2',
            'is_active' => true,
        ]);
        $grade3 = ChildProfile::create([
            'parent_user_id' => $parent->id,
            'nickname' => 'Lala',
            'grade_level' => 3,
            'grade_band' => '3-4',
            'is_active' => true,
        ]);
        $grade6 = ChildProfile::create([
            'parent_user_id' => $parent->id,
            'nickname' => 'Bima',
            'grade_level' => 6,
            'grade_band' => '5-6',
            'is_active' => true,
        ]);

        // All three grades can explore all 200 careers
        foreach ([$grade1, $grade3, $grade6] as $child) {
            $this->actingAs($parent, 'sanctum')
                ->getJson("/api/v1/children/{$child->id}/careers?per_page=12")
                ->assertOk()
                ->assertJsonPath('meta.total', 200)
                ->assertJsonPath('catalog_stats.total_active_catalog', 200);
        }

        // Detail endpoint adapts wording, spotlight, and prompt per grade band
        $astronom = Career::where('slug', 'astronom-ahli-antariksa')->firstOrFail();
        $d1 = $this->actingAs($parent, 'sanctum')->getJson("/api/v1/children/{$grade1->id}/careers/{$astronom->id}")->assertOk()->json('data');
        $d3 = $this->actingAs($parent, 'sanctum')->getJson("/api/v1/children/{$grade3->id}/careers/{$astronom->id}")->assertOk()->json('data');
        $d6 = $this->actingAs($parent, 'sanctum')->getJson("/api/v1/children/{$grade6->id}/careers/{$astronom->id}")->assertOk()->json('data');

        $this->assertEquals('Penjelasan Ramah Kelas 1–2 SD', $d1['grade_band_label']);
        $this->assertEquals('Penjelasan Eksploratif Kelas 3–4 SD', $d3['grade_band_label']);
        $this->assertEquals('Penjelasan Mendalam Kelas 5–6 SD', $d6['grade_band_label']);
        $this->assertEquals('Cerita Singkat', $d1['age_spotlight_label']);
        $this->assertEquals('Yuk Kenali Lebih Dekat', $d3['age_spotlight_label']);
        $this->assertEquals('Tantangan & Wawasan Profesi', $d6['age_spotlight_label']);
        $this->assertNotEquals($d1['age_story_or_note'], $d6['age_story_or_note']);
        $this->assertNotEquals($d1['age_prompt_text'], $d6['age_prompt_text']);
        $this->assertGreaterThanOrEqual(2, count($d1['exploration_activities']));
        $this->assertTrue($d1['exploration_activities'][0]['requires_adult_supervision']);
        $this->assertNotEmpty($d1['exploration_activities'][0]['safety_note']);
    }

    public function test_personal_recommendations_differ_across_three_child_profiles_with_diversity_and_honest_fallback(): void
    {
        $parent = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $domains = InterestExplorationDomain::all()->keyBy('code');

        // Anak A: cenderung Seni & Kreativitas (ART=96, BUD=88), OLA=NULL (belum dicoba!), akademik rendah (30%) tidak membatasi!
        $anakA = ChildProfile::create([
            'parent_user_id' => $parent->id,
            'nickname' => 'AnakA_Seni',
            'grade_level' => 4,
            'grade_band' => '3-4',
            'is_active' => true,
        ]);
        $this->seedDomainScores($anakA, $domains, [
            'ART' => 96.0, 'BUD' => 88.0, 'SOC' => 55.0, 'DIG' => 50.0,
            'INV' => 25.0, 'REA' => 20.0, 'CON' => 20.0, 'ENT' => 30.0,
            'ALM' => 35.0, 'KES' => 30.0, 'OLA' => null,
        ]);

        // Tambah hasil akademik rendah pada Anak A untuk memastikan nilai rendah tidak mengunci profesi
        $abilityAct = SdActivity::where('module_type', SdActivity::MODULE_ABILITY)->first();
        if ($abilityAct) {
            $attId = DB::table('child_activity_attempts')->insertGetId([
                'child_profile_id' => $anakA->id,
                'activity_id' => $abilityAct->id,
                'module_type' => SdActivity::MODULE_ABILITY,
                'grade_band_snapshot' => '3-4',
                'status' => 'completed',
                'started_at' => now()->subMinutes(10),
                'completed_at' => now(),
                'created_at' => now(),
                'updated_at' => now(),
            ]);
            $res = ChildActivityResult::create([
                'attempt_id' => $attId,
                'child_profile_id' => $anakA->id,
                'activity_id' => $abilityAct->id,
                'module_type' => SdActivity::MODULE_ABILITY,
                'grade_band_snapshot' => '3-4',
                'overall_score' => 30.0,
                'stars_earned' => 5,
                'calculated_at' => now(),
            ]);
            ChildActivityResultDetail::create([
                'result_id' => $res->id,
                'domain_code' => 'NUMERACY',
                'domain_name' => 'Numerasi',
                'raw_score' => 1,
                'max_score' => 5,
                'normalized_score' => 20.0,
                'rank' => 1,
            ]);
        }

        // Anak B: cenderung Sains & Teknologi (INV=96, DIG=94, REA=86), BUD=NULL
        $anakB = ChildProfile::create([
            'parent_user_id' => $parent->id,
            'nickname' => 'AnakB_SainsTek',
            'grade_level' => 5,
            'grade_band' => '5-6',
            'is_active' => true,
        ]);
        $this->seedDomainScores($anakB, $domains, [
            'INV' => 96.0, 'DIG' => 94.0, 'REA' => 86.0, 'ALM' => 65.0,
            'CON' => 55.0, 'KES' => 50.0, 'ART' => 20.0, 'SOC' => 25.0,
            'ENT' => 30.0, 'OLA' => 30.0, 'BUD' => null,
        ]);

        // Anak C: belum menyelesaikan eksplorasi minat sama sekali
        $anakC = ChildProfile::create([
            'parent_user_id' => $parent->id,
            'nickname' => 'AnakC_Baru',
            'grade_level' => 2,
            'grade_band' => '1-2',
            'is_active' => true,
        ]);

        $recA = $this->actingAs($parent, 'sanctum')->getJson("/api/v1/children/{$anakA->id}/careers/recommendations?limit=9")->assertOk()->json('data');
        $recB = $this->actingAs($parent, 'sanctum')->getJson("/api/v1/children/{$anakB->id}/careers/recommendations?limit=9")->assertOk()->json('data');
        $recC = $this->actingAs($parent, 'sanctum')->getJson("/api/v1/children/{$anakC->id}/careers/recommendations?limit=9")->assertOk()->json('data');

        // Mode verification
        $this->assertEquals('personalized', $recA['mode']);
        $this->assertTrue($recA['is_personalized']);
        $this->assertEquals('personalized', $recB['mode']);
        $this->assertTrue($recB['is_personalized']);
        $this->assertEquals('initial_exploration', $recC['mode']);
        $this->assertFalse($recC['is_personalized']);
        $this->assertStringContainsString('eksplorasi awal', mb_strtolower($recC['notice']));

        // Exact count 9, zero duplicate IDs, diverse categories
        $idsA = array_column($recA['items'], 'id');
        $idsB = array_column($recB['items'], 'id');
        $idsC = array_column($recC['items'], 'id');
        $this->assertCount(9, array_unique($idsA));
        $this->assertCount(9, array_unique($idsB));
        $this->assertCount(9, array_unique($idsC));

        // Top recommendations between Anak A (Seni) and Anak B (Sains/Teknologi) MUST differ meaningfully
        $topA = array_slice($idsA, 0, 4);
        $topB = array_slice($idsB, 0, 4);
        $this->assertNotEquals($topA, $topB);
        $this->assertLessThan(2, count(array_intersect($topA, $topB)));

        // Anak A high-match cards align with ART/BUD; Anak B high-match cards align with INV/DIG/REA
        $aHighDomains = collect(array_slice($recA['items'], 0, 4))
            ->flatMap(static fn ($item) => array_column($item['interest_domains'], 'code'))
            ->all();
        $this->assertContains('ART', $aHighDomains);

        $bHighDomains = collect(array_slice($recB['items'], 0, 4))
            ->flatMap(static fn ($item) => array_column($item['interest_domains'], 'code'))
            ->all();
        $this->assertTrue(in_array('INV', $bHighDomains, true) || in_array('DIG', $bHighDomains, true));

        // Diversity check: at least 6 distinct categories for personalized & 9 for initial exploration
        $this->assertGreaterThanOrEqual(6, count(array_unique(array_column($recA['items'], 'category'))));
        $this->assertGreaterThanOrEqual(6, count(array_unique(array_column($recB['items'], 'category'))));
        $this->assertEquals(9, count(array_unique(array_column($recC['items'], 'category'))));

        // All 3 tiers present in personalized recommendations & zero deterministic "pasti cocok" claims
        foreach ([$recA, $recB] as $rec) {
            $tiers = array_unique(array_column($rec['items'], 'recommendation_tier'));
            $this->assertContains('high_match', $tiers);
            $this->assertContains('adjacent_bridge', $tiers);
            $this->assertContains('fresh_horizon', $tiers);
            foreach ($rec['items'] as $item) {
                $this->assertNotEmpty($item['reason']);
                $this->assertStringNotContainsString('pasti cocok', mb_strtolower($item['reason']));
            }
        }
    }

    public function test_favorites_view_tracking_tried_activities_filters_and_sorting_work_with_strict_isolation(): void
    {
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rendi = User::where('email', 'ayah.rendi@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Rafi')->firstOrFail();
        $dafa = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Dafa')->firstOrFail();

        $koki = Career::where('slug', 'koki-juru-masak')->firstOrFail();

        // Search, category (matches primary 7 + secondary 4 = 11), 11-domain filter & sorting
        $this->assertEquals(7, Career::where('category', 'Kuliner dan Makanan')->count());
        $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/children/{$rafi->id}/careers?category=".urlencode('Kuliner dan Makanan'))
            ->assertOk()
            ->assertJsonPath('meta.total', 11);

        $olaRes = $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/children/{$rafi->id}/careers?domain_code=OLA&sort=alphabetical")
            ->assertOk();
        $this->assertGreaterThanOrEqual(15, $olaRes->json('meta.total'));

        // Open detail twice -> view_count increments to 2
        $this->actingAs($nadia, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/careers/{$koki->id}")->assertOk()->assertJsonPath('data.view_count', 1);
        $this->actingAs($nadia, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/careers/{$koki->id}")->assertOk()->assertJsonPath('data.view_count', 2);

        // Mark exploration activity tried
        $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/careers/{$koki->id}/tried-activity", ['activity_key' => 'act_1'])
            ->assertOk()
            ->assertJsonPath('data.is_tried', true);

        // Save favorite (isolated to Rafi, NOT Dafa!)
        $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/favorite-careers/{$koki->id}")
            ->assertOk()
            ->assertJsonPath('data.is_favorited', true);

        $this->assertEquals(1, DB::table('child_favorite_careers')->where('child_profile_id', $rafi->id)->where('career_id', $koki->id)->count());
        $this->assertEquals(0, DB::table('child_favorite_careers')->where('child_profile_id', $dafa->id)->where('career_id', $koki->id)->count());

        $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/children/{$rafi->id}/careers/favorites")
            ->assertOk()
            ->assertJsonPath('data.0.id', $koki->id);

        // Parent exploration summary works & uses non-deterministic wording
        $parentSummary = $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/parent/children/{$rafi->id}/career-explorations")
            ->assertOk();
        $this->assertEquals(1, $parentSummary->json('data.summary.unique_careers_viewed'));
        $this->assertEquals(2, $parentSummary->json('data.summary.total_views'));
        $this->assertEquals(1, $parentSummary->json('data.summary.tried_activities_count'));

        // Explicit DELETE favorite
        $this->actingAs($nadia, 'sanctum')
            ->deleteJson("/api/v1/children/{$rafi->id}/favorite-careers/{$koki->id}")
            ->assertOk()
            ->assertJsonPath('data.is_favorited', false);

        // Cross-family security isolation (Ayah Rendi cannot touch Rafi's endpoints!)
        $this->actingAs($rendi, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/careers/recommendations")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/careers/favorites")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->getJson("/api/v1/children/{$rafi->id}/careers/{$koki->id}")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->postJson("/api/v1/children/{$rafi->id}/careers/{$koki->id}/tried-activity", ['activity_key' => 'act_1'])->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->deleteJson("/api/v1/children/{$rafi->id}/favorite-careers/{$koki->id}")->assertForbidden();
        $this->actingAs($rendi, 'sanctum')->getJson("/api/v1/parent/children/{$rafi->id}/career-explorations")->assertForbidden();
    }

    public function test_admin_crud_duplicate_validation_status_toggle_and_favorite_preservation(): void
    {
        $admin = User::where('email', 'admin@majorfit.id')->firstOrFail();
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->firstOrFail();
        $artDomain = InterestExplorationDomain::where('code', 'ART')->firstOrFail();
        $budDomain = InterestExplorationDomain::where('code', 'BUD')->firstOrFail();

        // Stats overview & RBAC
        $this->actingAs($nadia, 'sanctum')->getJson('/api/v1/admin/careers')->assertForbidden();
        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/v1/admin/careers')
            ->assertOk()
            ->assertJsonPath('stats.total', 200)
            ->assertJsonPath('stats.active', 200)
            ->assertJsonPath('stats.kid_visible', 200)
            ->assertJsonPath('stats.mapped_11_domains', 200)
            ->assertJsonPath('stats.unmapped_11_domains', 0);

        // Reject duplicate title & slug
        $this->actingAs($admin, 'sanctum')
            ->postJson('/api/v1/admin/careers', [
                'title' => 'Dokter Hewan',
                'category' => 'Kesehatan dan Kedokteran',
                'description' => 'Percobaan input duplikat dokter hewan.',
            ])
            ->assertUnprocessable();

        $this->actingAs($admin, 'sanctum')
            ->postJson('/api/v1/admin/careers', [
                'title' => 'Nama Baru Tapi Slug Sama',
                'slug' => 'dokter-hewan',
                'category' => 'Kesehatan dan Kedokteran',
                'description' => 'Percobaan input duplikat slug.',
            ])
            ->assertUnprocessable();

        // Create new rich career mapped to 11 domains
        $created = $this->actingAs($admin, 'sanctum')
            ->postJson('/api/v1/admin/careers', [
                'title' => 'Perajin Batik Tulis',
                'kid_friendly_title' => 'Pembatik Cilik Nusantara',
                'category' => 'Budaya dan Bahasa',
                'secondary_categories' => ['Seni dan Kreativitas'],
                'short_description' => 'Membuat kain batik dengan motif indah warisan budaya Indonesia.',
                'description' => 'Perajin batik tulis menggambar pola tradisional di atas kain memakai canting dan pewarna kain.',
                'workplace' => 'Sanggar batik tradisional',
                'tools_used' => ['Kain mori', 'Canting', 'Pewarna alam'],
                'related_subjects' => ['Seni Budaya', 'IPAS'],
                'exploration_activities' => [
                    [
                        'key' => 'act_1',
                        'title' => 'Gambar Motif Batik Kertas',
                        'description' => 'Buat pola kawung atau parang sederhana di kertas gambar dengan krayon.',
                        'materials' => ['Kertas', 'Krayon'],
                        'requires_adult_supervision' => false,
                    ],
                ],
                'domain_mappings' => [
                    ['domain_id' => $budDomain->id, 'relevance_weight' => 3],
                    ['domain_id' => $artDomain->id, 'relevance_weight' => 3],
                ],
            ])
            ->assertCreated();

        $newId = $created->json('data.id');

        // Child saves the new career as favorite
        $this->actingAs($nadia, 'sanctum')
            ->postJson("/api/v1/children/{$rafi->id}/favorite-careers/{$newId}")
            ->assertOk();

        // Admin deactivates via PATCH /status -> hidden from Child Mode (404), favorite row STILL preserved!
        $this->actingAs($admin, 'sanctum')
            ->patchJson("/api/v1/admin/careers/{$newId}/status", ['is_active' => false])
            ->assertOk()
            ->assertJsonPath('data.is_active', false);

        $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/children/{$rafi->id}/careers/{$newId}")
            ->assertNotFound();

        $this->assertDatabaseHas('child_favorite_careers', [
            'child_profile_id' => $rafi->id,
            'career_id' => $newId,
        ]);

        // Reactivate -> visible again!
        $this->actingAs($admin, 'sanctum')
            ->patchJson("/api/v1/admin/careers/{$newId}/status", ['is_active' => true])
            ->assertOk()
            ->assertJsonPath('data.is_active', true);

        $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/children/{$rafi->id}/careers/{$newId}")
            ->assertOk();

        // Analytics integrates career KPIs
        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/v1/admin/sd/dashboard')
            ->assertOk()
            ->assertJsonPath('data.kpis.kid_visible_careers', 201)
            ->assertJsonPath('data.kpis.careers_mapped_11_domains', 201);
    }

    private function seedDomainScores(ChildProfile $child, $domains, array $scoresByCode): void
    {
        InterestExplorationSession::create([
            'child_profile_id' => $child->id,
            'grade_level_snapshot' => $child->grade_level,
            'grade_band_snapshot' => $child->grade_band,
            'cycle_number' => 1,
            'session_in_cycle' => 1,
            'status' => InterestExplorationSession::STATUS_COMPLETED,
            'questions_snapshot' => [],
            'total_questions' => 11,
            'answered_count' => 11,
            'valid_answered_count' => count(array_filter($scoresByCode, static fn ($v) => $v !== null)),
            'null_answered_count' => count(array_filter($scoresByCode, static fn ($v) => $v === null)),
            'started_at' => now()->subMinutes(15),
            'completed_at' => now(),
        ]);

        foreach ($scoresByCode as $code => $score) {
            $dom = $domains->get($code);
            if (! $dom) {
                continue;
            }
            InterestExplorationDomainScore::create([
                'child_profile_id' => $child->id,
                'domain_id' => $dom->id,
                'domain_code' => $code,
                'grade_band' => $child->grade_band,
                'interest_score' => $score,
                'raw_score_sum' => $score === null ? 0 : (int) round(($score / 100) * 12),
                'valid_answers_count' => $score === null ? 0 : 4,
                'null_answers_count' => $score === null ? 1 : 0,
                'total_answers_count' => $score === null ? 1 : 4,
                'completeness_percentage' => $score === null ? 0 : 100,
                'sufficiency_level' => $score === null ? 'insufficient_data' : 'sufficient',
                'interpretation_code' => $score === null ? 'insufficient_data' : ($score >= 70 ? 'emerging_strong' : 'moderate'),
                'interpretation_label' => $score === null ? 'Belum dieksplorasi' : 'Cukup data',
                'interpretation_description' => 'Data pengujian otomatis.',
                'can_show_tendency' => $score !== null,
                'calculated_at' => now(),
            ]);
        }
    }
}
