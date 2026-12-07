<?php

namespace Database\Seeders;

use App\Models\Career;
use App\Models\InterestCategory;
use Illuminate\Database\Seeder;
use RuntimeException;

class SdCareersCatalogSeeder extends Seeder
{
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

        foreach ($decoded as $row) {
            if (! is_array($row) || empty($row['slug'])) {
                continue;
            }

            $codes = is_array($row['interest_category_codes'] ?? null)
                ? $row['interest_category_codes']
                : [];

            $attributes = [
                'title' => $row['title'],
                'kid_friendly_title' => $row['kid_friendly_title'] ?? $row['title'],
                'category' => $row['category'],
                'description' => $row['description'],
                'kid_friendly_description' => $row['kid_friendly_description'] ?? $row['description'],
                'kid_fun_facts' => $row['kid_fun_facts'] ?? [],
                'kid_daily_activities' => $row['kid_daily_activities'] ?? [],
                'illustration_key' => $row['illustration_key'] ?? 'star',
                'audio_url' => $row['audio_url'] ?? null,
                'min_grade_level' => (int) ($row['min_grade_level'] ?? 1),
                'is_kid_visible' => (bool) ($row['is_kid_visible'] ?? true),
                'responsibilities' => $row['responsibilities'] ?? [],
                'required_skills' => $row['required_skills'] ?? [],
                'education_requirements' => $row['education_requirements'] ?? null,
                'career_path' => $row['career_path'] ?? [],
                'growth_outlook' => $row['growth_outlook'] ?? null,
                'is_active' => (bool) ($row['is_active'] ?? true),
            ];

            $career = Career::withTrashed()->firstOrCreate(
                ['slug' => $row['slug']],
                $attributes
            );

            $categoryIds = [];
            foreach ($codes as $code) {
                if (isset($categoryIdsByCode[$code])) {
                    $categoryIds[] = $categoryIdsByCode[$code];
                }
            }

            if ($categoryIds !== []) {
                $career->interestCategories()->syncWithoutDetaching($categoryIds);
            }
        }
    }
}
