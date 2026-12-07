<?php

namespace Database\Seeders;

use App\Models\Career;
use App\Models\InterestCategory;
use App\Models\InterestExplorationDomain;
use Illuminate\Database\Seeder;
use RuntimeException;

class SdCareersCatalogSeeder extends Seeder
{
    /**
     * Impor katalog 200 profesi SD secara idempoten.
     * - Tidak pernah menghapus atau mengubah primary key 108 profesi lama.
     * - Mempertahankan seluruh relasi `child_favorite_careers` & `child_career_explorations`.
     * - Melengkapi kolom edukatif baru & pemetaan 11 bidang minat pada profesi lama maupun baru.
     */
    public function run(): void
    {
        $path = database_path('data/sd_careers_catalog.json');
        if (! is_file($path)) {
            throw new RuntimeException("File katalog profesi SD tidak ditemukan: {$path}");
        }

        $decoded = json_decode((string) file_get_contents($path), true);
        if (! is_array($decoded)) {
            throw new RuntimeException('Format JSON sd_careers_catalog.json tidak valid.');
        }

        $categoryIdsByCode = InterestCategory::query()
            ->pluck('id', 'code')
            ->all();

        $domainIdsByCode = InterestExplorationDomain::query()
            ->pluck('id', 'code')
            ->all();

        foreach ($decoded as $row) {
            if (! is_array($row) || empty($row['slug'])) {
                continue;
            }

            $codes = is_array($row['interest_category_codes'] ?? null)
                ? $row['interest_category_codes']
                : [];
            $domainMappings = is_array($row['domain_mappings'] ?? null)
                ? $row['domain_mappings']
                : [];

            $attributes = [
                'title' => $row['title'],
                'kid_friendly_title' => $row['kid_friendly_title'] ?? $row['title'],
                'category' => $row['category'],
                'secondary_categories' => $row['secondary_categories'] ?? [],
                'description' => $row['description'],
                'kid_friendly_description' => $row['kid_friendly_description'] ?? $row['description'],
                'short_description' => $row['short_description'] ?? null,
                'purpose' => $row['purpose'] ?? null,
                'who_they_help' => $row['who_they_help'] ?? null,
                'workplace' => $row['workplace'] ?? null,
                'work_environment_examples' => $row['work_environment_examples'] ?? [],
                'tools_used' => $row['tools_used'] ?? [],
                'kid_fun_facts' => $row['kid_fun_facts'] ?? [],
                'kid_daily_activities' => $row['kid_daily_activities'] ?? [],
                'exploration_activities' => $row['exploration_activities'] ?? [],
                'grade_band_content' => $row['grade_band_content'] ?? null,
                'illustration_key' => $row['illustration_key'] ?? 'star',
                'image_url' => $row['image_url'] ?? null,
                'audio_url' => $row['audio_url'] ?? null,
                'min_grade_level' => (int) ($row['min_grade_level'] ?? 1),
                'is_kid_visible' => (bool) ($row['is_kid_visible'] ?? true),
                'catalog_batch' => (string) ($row['catalog_batch'] ?? 'core_108'),
                'responsibilities' => $row['responsibilities'] ?? [],
                'required_skills' => $row['required_skills'] ?? [],
                'soft_skills' => $row['soft_skills'] ?? [],
                'related_subjects' => $row['related_subjects'] ?? [],
                'education_requirements' => $row['education_requirements'] ?? null,
                'career_path' => $row['career_path'] ?? [],
                'growth_outlook' => $row['growth_outlook'] ?? null,
                'is_active' => (bool) ($row['is_active'] ?? true),
            ];

            $existing = Career::withTrashed()->where('slug', $row['slug'])->first();

            if ($existing) {
                // Pertahankan primary key, slug, dan status aktif/arsip jika sudah diarsipkan admin;
                // lengkapi/perbarui konten edukatif SD versi 200 profesi secara idempoten.
                $updatePayload = collect($attributes)->except(['is_active', 'is_kid_visible'])->all();
                if ($existing->short_description === null || $existing->exploration_activities === null || $existing->grade_band_content === null) {
                    $existing->update($updatePayload);
                }
                $career = $existing;
            } else {
                $career = Career::create(array_merge(['slug' => $row['slug']], $attributes));
            }

            $categoryIds = [];
            foreach ($codes as $code) {
                if (isset($categoryIdsByCode[$code])) {
                    $categoryIds[] = $categoryIdsByCode[$code];
                }
            }
            if ($categoryIds !== []) {
                $career->interestCategories()->syncWithoutDetaching($categoryIds);
            }

            if ($domainIdsByCode !== [] && $domainMappings !== []) {
                $syncPayload = [];
                foreach ($domainMappings as $domainCode => $weight) {
                    if (isset($domainIdsByCode[$domainCode])) {
                        $w = max(1, min(3, (int) $weight));
                        $syncPayload[$domainIdsByCode[$domainCode]] = ['relevance_weight' => $w];
                    }
                }
                if ($syncPayload !== []) {
                    $career->interestExplorationDomains()->syncWithoutDetaching($syncPayload);
                }
            }
        }
    }
}
