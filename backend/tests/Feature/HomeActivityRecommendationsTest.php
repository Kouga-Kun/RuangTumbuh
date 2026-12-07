<?php

namespace Tests\Feature;

use App\Models\AdminAuditLog;
use App\Models\ChildHomeActivityRecommendation;
use App\Models\ChildProfile;
use App\Models\HomeActivityTemplate;
use App\Models\InterestCategory;
use App\Models\SdActivity;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class HomeActivityRecommendationsTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    private function completeChildActivities(
        User $parent,
        ChildProfile $child,
        string $preferredInterestCode,
    ): void {
        $preferredCatId = InterestCategory::where('code', $preferredInterestCode)->value('id');

        $interestAct = SdActivity::where('module_type', SdActivity::MODULE_INTEREST)
            ->where('grade_band', $child->grade_band)
            ->where('is_active', true)
            ->with('questions.options')
            ->firstOrFail();

        $intAttemptId = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$child->id}/activities/{$interestAct->id}/attempts")
            ->assertCreated()
            ->json('data.id');

        $intAnswers = $interestAct->questions->map(function ($q) use ($preferredCatId) {
            $preferredOpt = $q->options->firstWhere('mapped_interest_category_id', $preferredCatId);
            $chosen = $preferredOpt ?? $q->options->first();

            return ['question_id' => $q->id, 'option_id' => $chosen->id];
        })->values()->all();

        $this->actingAs($parent, 'sanctum')
            ->putJson("/api/v1/children/{$child->id}/attempts/{$intAttemptId}/answers", ['answers' => $intAnswers])
            ->assertOk();

        $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$child->id}/attempts/{$intAttemptId}/submit")
            ->assertOk();

        $abilityAct = SdActivity::where('module_type', SdActivity::MODULE_ABILITY)
            ->where('grade_band', $child->grade_band)
            ->where('is_active', true)
            ->with('questions.options')
            ->firstOrFail();

        $ablAttemptId = $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$child->id}/activities/{$abilityAct->id}/attempts")
            ->assertCreated()
            ->json('data.id');

        $ablAnswers = $abilityAct->questions->map(function ($q, int $i) {
            $opt = ($i % 2 === 0)
                ? ($q->options->firstWhere('is_correct', true) ?? $q->options->first())
                : ($q->options->firstWhere('is_correct', false) ?? $q->options->first());

            return ['question_id' => $q->id, 'option_id' => $opt->id];
        })->values()->all();

        $this->actingAs($parent, 'sanctum')
            ->putJson("/api/v1/children/{$child->id}/attempts/{$ablAttemptId}/answers", ['answers' => $ablAnswers])
            ->assertOk();

        $this->actingAs($parent, 'sanctum')
            ->postJson("/api/v1/children/{$child->id}/attempts/{$ablAttemptId}/submit")
            ->assertOk();
    }

    public function test_grade_2_4_6_children_each_receive_seven_distinct_age_adapted_personalized_recommendations(): void
    {
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Rafi')->firstOrFail();   // Kls 2 (1-2)
        $alya = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Alya')->firstOrFail();   // Kls 4 (3-4)
        $dafa = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Dafa')->firstOrFail();   // Kls 6 (5-6)

        $this->completeChildActivities($nadia, $rafi, 'ART');
        $this->completeChildActivities($nadia, $alya, 'NATURE');
        $this->completeChildActivities($nadia, $dafa, 'MAKER');

        $cases = [
            [$rafi, '1-2', ['Alya', 'Dafa'], 'ART_STUDIO'],
            [$alya, '3-4', ['Rafi', 'Dafa'], 'SCIENCE_NATURE'],
            [$dafa, '5-6', ['Rafi', 'Alya'], 'BUILD_DESIGN'],
        ];

        $titlesByBand = [];

        foreach ($cases as [$child, $expectedBand, $otherNames, $expectedTopCategory]) {
            $summary = $this->actingAs($nadia, 'sanctum')
                ->getJson("/api/v1/parent/children/{$child->id}/summary")
                ->assertOk();

            $envelope = $summary->json('data.home_activity_recommendations');
            $this->assertNotNull($envelope);
            $this->assertSame(7, $envelope['count']);
            $this->assertSame('personalized', $envelope['mode']);
            $this->assertFalse($envelope['is_initial_exploration']);
            $this->assertSame($expectedBand, $envelope['grade_band']);
            $this->assertNotEmpty($envelope['data_sources']['labels']);

            $items = $envelope['items'];
            $this->assertCount(7, $items);

            // Backward-compatible parent_recommendations.home_activities also stores 7 enriched items
            $this->assertCount(7, $summary->json('data.recommendation.home_activities'));

            // All 7 canonical categories covered with no duplicates
            $categoryCodes = array_column($items, 'category_code');
            $this->assertCount(7, array_unique($categoryCodes));
            foreach (HomeActivityTemplate::categoryCodes() as $expectedCat) {
                $this->assertContains($expectedCat, $categoryCodes);
            }

            // Personalization prioritizes the child's dominant interest category near the top
            $topThreeCats = array_slice($categoryCodes, 0, 3);
            $this->assertContains($expectedTopCategory, $topThreeCats, "Expected {$expectedTopCategory} in top 3 for {$child->nickname}");

            $titlesByBand[$expectedBand] = array_column($items, 'title');

            foreach ($items as $idx => $item) {
                $this->assertSame($idx + 1, $item['rank_order']);
                $this->assertSame($child->id, $item['child_profile_id']);
                $this->assertSame($expectedBand, $item['grade_band_snapshot']);
                $this->assertNotEmpty($item['title']);
                $this->assertNotEmpty($item['category_name']);
                $this->assertNotEmpty($item['reason']);
                $this->assertStringContainsString($child->nickname, $item['reason']);
                foreach ($otherNames as $other) {
                    $this->assertStringNotContainsString($other, $item['reason'], "Leakage of {$other} in {$child->nickname}'s reason");
                }
                $this->assertNotEmpty($item['potentials_explored']);
                $this->assertNotEmpty($item['benefit_explanation']);
                $this->assertNotEmpty($item['materials']);
                $this->assertGreaterThanOrEqual(3, count($item['steps']));
                $this->assertLessThanOrEqual(7, count($item['steps']));
                $this->assertNotEmpty($item['duration_label']);
                $this->assertNotEmpty($item['parent_role']);
                $this->assertNotEmpty($item['observation_points']);
                $this->assertStringContainsString('bukan alat diagnosis', mb_strtolower($item['observation_disclaimer']));
                $this->assertNotEmpty($item['safety_notes']);
                $this->assertNotEmpty($item['data_sources']);
                $this->assertNotEmpty($item['generated_at']);
            }

            // Detail endpoint works for own child item
            $firstId = $items[0]['id'];
            $this->actingAs($nadia, 'sanctum')
                ->getJson("/api/v1/parent/children/{$child->id}/home-activities/{$firstId}")
                ->assertOk()
                ->assertJsonPath('data.id', $firstId)
                ->assertJsonPath('data.child_profile_id', $child->id);

            // Refresh rotates variants cleanly while still persisting 7 distinct categories
            $beforeTplIds = array_column($items, 'template_id');
            $refreshed = $this->actingAs($nadia, 'sanctum')
                ->postJson("/api/v1/parent/children/{$child->id}/home-activities/refresh")
                ->assertCreated()
                ->json('data');
            $this->assertCount(7, $refreshed['items']);
            $afterTplIds = array_column($refreshed['items'], 'template_id');
            $this->assertNotSame($beforeTplIds, $afterTplIds, 'Refreshing should rotate activity variants when bank has 2+ variants per band.');

            // Progress report compatibility remains intact
            $report = $this->actingAs($nadia, 'sanctum')
                ->postJson("/api/v1/parent/children/{$child->id}/reports/generate", ['days' => 30])
                ->assertCreated()
                ->json('data');
            $this->assertNotEmpty($report['parent_action_items']);
        }

        // Titles across 1-2, 3-4, 5-6 are completely distinct (adapted per grade band)
        $this->assertEmpty(array_intersect($titlesByBand['1-2'], $titlesByBand['3-4']));
        $this->assertEmpty(array_intersect($titlesByBand['3-4'], $titlesByBand['5-6']));
        $this->assertEmpty(array_intersect($titlesByBand['1-2'], $titlesByBand['5-6']));
    }

    public function test_child_without_data_gets_seven_initial_exploration_activities_and_single_answer_is_not_personalized(): void
    {
        $admin = User::where('email', 'admin@majorfit.id')->firstOrFail();
        $rendi = User::where('email', 'ayah.rendi@parent.majorfit.id')->firstOrFail();
        $kira = ChildProfile::where('parent_user_id', $rendi->id)->firstOrFail(); // Kls 3 (3-4), 0 aktivitas

        // 0 activity data -> recommendation stays null (no fake profile), while home_activity_recommendations returns 7 Eksplorasi Awal items
        $summary = $this->actingAs($rendi, 'sanctum')
            ->getJson("/api/v1/parent/children/{$kira->id}/summary")
            ->assertOk();

        $this->assertNull($summary->json('data.recommendation'));
        $envelope = $summary->json('data.home_activity_recommendations');
        $this->assertSame(7, $envelope['count']);
        $this->assertSame('initial_exploration', $envelope['mode']);
        $this->assertTrue($envelope['is_initial_exploration']);
        $this->assertStringContainsString('Eksplorasi Awal', $envelope['badge_label']);
        $this->assertSame('3-4', $envelope['grade_band']);
        $this->assertCount(7, $envelope['items']);
        foreach ($envelope['items'] as $item) {
            $this->assertTrue($item['is_initial_exploration']);
            $this->assertSame('Eksplorasi Awal', $item['priority_label']);
            $this->assertSame('3-4', $item['grade_band_snapshot']);
            $this->assertStringContainsString('eksplorasi awal', mb_strtolower($item['reason']));
        }

        // Refreshing home activities for 0-data child succeeds with rotated initial exploration ideas
        $beforeIds = array_column($envelope['items'], 'template_id');
        $refreshed = $this->actingAs($rendi, 'sanctum')
            ->postJson("/api/v1/parent/children/{$kira->id}/home-activities/refresh")
            ->assertCreated()
            ->json('data');
        $this->assertTrue($refreshed['is_initial_exploration']);
        $this->assertCount(7, $refreshed['items']);
        $this->assertNotSame($beforeIds, array_column($refreshed['items'], 'template_id'));

        // Create a 1-question mini activity and have Kira answer ONLY 1 question -> MUST STILL be initial_exploration (< 3 answers!)
        $artCatId = InterestCategory::where('code', 'ART')->value('id');
        $miniAct = $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/sd-activities', [
            'code' => 'SD_SINGLE_Q_34',
            'module_type' => 'interest_exploration',
            'grade_band' => '3-4',
            'title' => 'Mini 1 Soal',
            'kid_title' => 'Mini 1 Soal',
            'is_active' => true,
        ])->assertCreated()->json('data');

        $q = $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/sd-questions', [
            'activity_id' => $miniAct['id'],
            'interest_category_id' => $artCatId,
            'prompt_text' => 'Pilih satu kegiatan!',
            'options' => [
                ['option_label' => 'A', 'option_text' => 'Melukis', 'mapped_interest_category_id' => $artCatId, 'score_value' => 3],
                ['option_label' => 'B', 'option_text' => 'Membaca', 'mapped_interest_category_id' => $artCatId, 'score_value' => 1],
            ],
        ])->assertCreated()->json('data');

        $attId = $this->actingAs($rendi, 'sanctum')
            ->postJson("/api/v1/children/{$kira->id}/activities/{$miniAct['id']}/attempts")
            ->assertCreated()->json('data.id');

        $this->actingAs($rendi, 'sanctum')
            ->putJson("/api/v1/children/{$kira->id}/attempts/{$attId}/answers", [
                'answers' => [['question_id' => $q['id'], 'option_id' => $q['options'][0]['id']]],
            ])->assertOk();

        $this->actingAs($rendi, 'sanctum')
            ->postJson("/api/v1/children/{$kira->id}/attempts/{$attId}/submit")
            ->assertOk();

        $afterSingle = $this->actingAs($rendi, 'sanctum')
            ->getJson("/api/v1/parent/children/{$kira->id}/home-activities")
            ->assertOk()
            ->json('data');

        $this->assertSame('initial_exploration', $afterSingle['mode']);
        $this->assertTrue($afterSingle['is_initial_exploration']);
        $this->assertSame(1, $afterSingle['data_sources']['total_completed_answers']);
    }

    public function test_strict_cross_family_and_sibling_isolation_on_home_activities_endpoints(): void
    {
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rendi = User::where('email', 'ayah.rendi@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Rafi')->firstOrFail();
        $dafa = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Dafa')->firstOrFail();

        $rafiData = $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/parent/children/{$rafi->id}/home-activities")
            ->assertOk()
            ->json('data');
        $rafiItemId = $rafiData['items'][0]['id'];

        // Cross-family blocked (403)
        $this->actingAs($rendi, 'sanctum')
            ->getJson("/api/v1/parent/children/{$rafi->id}/home-activities")
            ->assertForbidden();
        $this->actingAs($rendi, 'sanctum')
            ->postJson("/api/v1/parent/children/{$rafi->id}/home-activities/refresh")
            ->assertForbidden();
        $this->actingAs($rendi, 'sanctum')
            ->getJson("/api/v1/parent/children/{$rafi->id}/home-activities/{$rafiItemId}")
            ->assertForbidden();

        // Sibling cross-item lookup rejected (404)
        $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/parent/children/{$dafa->id}/home-activities/{$rafiItemId}")
            ->assertNotFound();
    }

    public function test_admin_crud_home_activity_bank_propagates_to_parent_and_logs_audit(): void
    {
        $admin = User::where('email', 'admin@majorfit.id')->firstOrFail();
        $nadia = User::where('email', 'ibu.nadia@parent.majorfit.id')->firstOrFail();
        $rafi = ChildProfile::where('parent_user_id', $nadia->id)->where('nickname', 'Rafi')->firstOrFail();

        // Non-admin rejected
        $this->actingAs($nadia, 'sanctum')
            ->getJson('/api/v1/admin/home-activities')
            ->assertForbidden();

        // 42 seeded templates (14 per grade band)
        $list = $this->actingAs($admin, 'sanctum')
            ->getJson('/api/v1/admin/home-activities')
            ->assertOk();
        $this->assertCount(42, $list->json('data'));
        $this->assertSame(14, $list->json('meta.active_count_by_band.1-2'));
        $this->assertSame(14, $list->json('meta.active_count_by_band.3-4'));
        $this->assertSame(14, $list->json('meta.active_count_by_band.5-6'));

        // Rejects fewer than 3 steps
        $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/home-activities', [
            'category_code' => 'ART_STUDIO',
            'grade_band' => '1-2',
            'title' => 'Kegiatan Kurang Langkah',
            'short_description' => 'Deskripsi singkat kegiatan uji validasi.',
            'potentials_explored' => ['Kreativitas'],
            'benefit_explanation' => 'Memberikan kesempatan anak bereksplorasi seni secara bebas.',
            'materials' => ['Kertas'],
            'steps' => ['Langkah 1', 'Langkah 2'],
            'duration_label' => '15 menit',
            'parent_role' => ['Mendampingi anak'],
            'observation_points' => ['Apakah anak senang?'],
            'safety_notes' => 'Gunakan bahan aman untuk anak.',
            'default_reason' => 'Kegiatan eksplorasi awal seni untuk kelas 1-2.',
        ])->assertStatus(422);

        // Create custom ART_STUDIO (1-2) and deactivate seeded ART_STUDIO (1-2)
        $existingArtIds = HomeActivityTemplate::where('category_code', 'ART_STUDIO')
            ->where('grade_band', '1-2')
            ->pluck('id')
            ->all();

        $created = $this->actingAs($admin, 'sanctum')->postJson('/api/v1/admin/home-activities', [
            'category_code' => 'ART_STUDIO',
            'grade_band' => '1-2',
            'title' => 'Cap Jari Pohon Musim Semi Custom Admin',
            'short_description' => 'Membuat daun pohon warna-warni menggunakan teknik cap jari dengan cat aman.',
            'potentials_explored' => ['Kreativitas', 'Motorik halus', 'Imajinasi'],
            'benefit_explanation' => 'Dapat membantu melatih sensorik jari serta memberikan pengalaman eksplorasi warna yang ceria.',
            'materials' => ['Kertas gambar', 'Cat jari non-toksik', 'Tisu basah'],
            'steps' => [
                'Gambar batang pohon sederhana bersama anak.',
                'Celupkan ujung jari ke cat non-toksik secukupnya.',
                'Capkan jari membentuk daun warna-warni lalu cuci tangan bersama.',
            ],
            'duration_label' => '15–20 menit',
            'parent_role' => ['Memberi kebebasan memilih warna daun.'],
            'observation_points' => ['Apakah anak menikmati sensasi cat jari?'],
            'safety_notes' => 'Pastikan cat berlabel aman dan cuci tangan dengan sabun sesudahnya.',
            'default_reason' => 'Cocok sebagai eksplorasi awal seni ramah anak kelas 1–2 SD.',
            'is_active' => true,
        ])->assertCreated()->json('data');

        foreach ($existingArtIds as $oldId) {
            $this->actingAs($admin, 'sanctum')
                ->putJson("/api/v1/admin/home-activities/{$oldId}", ['is_active' => false])
                ->assertOk();
        }

        // Propagates directly to Rafi's 7 recommendations without Flutter code change
        $rafiRecs = $this->actingAs($nadia, 'sanctum')
            ->getJson("/api/v1/parent/children/{$rafi->id}/home-activities")
            ->assertOk()
            ->json('data.items');
        $this->assertCount(7, $rafiRecs);
        $this->assertContains('Cap Jari Pohon Musim Semi Custom Admin', array_column($rafiRecs, 'title'));

        // Persisted in child_home_activity_recommendations table
        $this->assertGreaterThanOrEqual(7, ChildHomeActivityRecommendation::where('child_profile_id', $rafi->id)->count());

        // Update + Archive + verify audit logs
        $this->actingAs($admin, 'sanctum')
            ->putJson("/api/v1/admin/home-activities/{$created['id']}", ['title' => 'Cap Jari Pohon Revisi'])
            ->assertOk()
            ->assertJsonPath('data.title', 'Cap Jari Pohon Revisi');

        $this->actingAs($admin, 'sanctum')
            ->deleteJson("/api/v1/admin/home-activities/{$created['id']}")
            ->assertOk();

        $this->assertTrue(AdminAuditLog::where('action', 'home_activity.created')->where('entity_id', $created['id'])->exists());
        $this->assertTrue(AdminAuditLog::where('action', 'home_activity.updated')->where('entity_id', $created['id'])->exists());
        $this->assertTrue(AdminAuditLog::where('action', 'home_activity.archived')->where('entity_id', $created['id'])->exists());
    }
}
