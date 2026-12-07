<?php

namespace Database\Seeders;

use App\Models\InterestExplorationDomain;
use App\Models\InterestExplorationQuestion;
use Illuminate\Database\Seeder;
use RuntimeException;

class InterestExploration132Seeder extends Seeder
{
    public function run(): void
    {
        $path = database_path('data/kenali_minatku_132_questions.json');
        if (! is_file($path)) {
            throw new RuntimeException("Dataset Kenali Minatku tidak ditemukan: {$path}");
        }

        $decoded = json_decode((string) file_get_contents($path), true);
        if (! is_array($decoded) || empty($decoded['domains']) || empty($decoded['questions'])) {
            throw new RuntimeException('Format JSON dataset Kenali Minatku tidak valid.');
        }

        $domains = $decoded['domains'];
        $questions = $decoded['questions'];
        $version = (string) ($decoded['version'] ?? InterestExplorationQuestion::SOURCE_VERSION);

        // Strict structural validation before seeding (11 domains, 132 unique questions, 44/band, 4/domain/band)
        if (count($domains) !== 11) {
            throw new RuntimeException('Dataset Kenali Minatku wajib memiliki tepat 11 bidang eksplorasi (ditemukan: ' . count($domains) . ').');
        }
        if (count($questions) !== 132) {
            throw new RuntimeException('Dataset Kenali Minatku wajib memiliki tepat 132 pertanyaan (ditemukan: ' . count($questions) . ').');
        }

        $seenCodes = [];
        $seenTexts = [];
        $bandCounts = ['1-2' => 0, '3-4' => 0, '5-6' => 0];
        $pairCounts = [];

        foreach ($questions as $q) {
            $code = trim((string) ($q['code'] ?? ''));
            $band = trim((string) ($q['grade_band'] ?? ''));
            $dom = trim((string) ($q['domain_code'] ?? ''));
            $text = trim((string) ($q['question_text'] ?? ''));
            $normText = mb_strtolower((string) preg_replace('/\s+/u', ' ', $text), 'UTF-8');

            if ($code === '' || $text === '' || ! array_key_exists($band, $bandCounts)) {
                throw new RuntimeException("Pertanyaan tidak lengkap atau kelompok kelas tidak valid: {$code}");
            }
            if (isset($seenCodes[$code])) {
                throw new RuntimeException("Kode pertanyaan duplikat: {$code}");
            }
            if (isset($seenTexts[$normText])) {
                throw new RuntimeException("Teks pertanyaan duplikat antara {$seenTexts[$normText]} dan {$code}");
            }

            $seenCodes[$code] = true;
            $seenTexts[$normText] = $code;
            $bandCounts[$band]++;
            $pairKey = "{$band}|{$dom}";
            $pairCounts[$pairKey] = ($pairCounts[$pairKey] ?? 0) + 1;
        }

        foreach ($bandCounts as $band => $count) {
            if ($count !== 44) {
                throw new RuntimeException("Kelompok kelas {$band} harus memiliki 44 pertanyaan (ditemukan: {$count}).");
            }
        }
        if (count($pairCounts) !== 33) {
            throw new RuntimeException('Harus ada tepat 33 pasangan (3 kelas x 11 bidang).');
        }
        foreach ($pairCounts as $pair => $count) {
            if ($count !== 4) {
                throw new RuntimeException("Pasangan {$pair} harus memiliki 4 pertanyaan (ditemukan: {$count}).");
            }
        }

        $domainMap = [];
        foreach ($domains as $d) {
            $model = InterestExplorationDomain::updateOrCreate(
                ['code' => $d['code']],
                [
                    'name' => $d['name'],
                    'short_name' => $d['short_name'],
                    'kid_label' => $d['kid_label'],
                    'domain_group' => $d['domain_group'],
                    'related_riasec_codes' => $d['related_riasec_codes'] ?? [],
                    'mapped_home_interest_code' => $d['mapped_home_interest_code'] ?? null,
                    'mapped_home_category_codes' => $d['mapped_home_category_codes'] ?? [],
                    'description' => $d['description'],
                    'parent_guidance' => $d['parent_guidance'],
                    'sample_activities' => $d['sample_activities'] ?? null,
                    'icon_key' => $d['icon_key'] ?? 'explore',
                    'color_hex' => $d['color_hex'] ?? '#2563EB',
                    'sort_order' => (int) ($d['sort_order'] ?? 1),
                    'is_active' => true,
                ]
            );
            $domainMap[$model->code] = $model;
        }

        // Idempotent question import: skip existing rows (including soft-deleted) so Admin edits are preserved!
        foreach ($questions as $idx => $q) {
            /** @var InterestExplorationDomain $domModel */
            $domModel = $domainMap[$q['domain_code']];
            $existing = InterestExplorationQuestion::withTrashed()
                ->where('code', $q['code'])
                ->first();

            if ($existing !== null) {
                continue;
            }

            InterestExplorationQuestion::create([
                'domain_id' => $domModel->id,
                'code' => $q['code'],
                'grade_band' => $q['grade_band'],
                'item_number' => (int) $q['item_number'],
                'question_text' => trim((string) $q['question_text']),
                'response_options' => InterestExplorationQuestion::adminResponseOptions(),
                'related_riasec_codes' => $domModel->related_riasec_codes ?? [],
                'source_version' => $version,
                'is_active' => true,
                'sort_order' => $idx + 1,
            ]);
        }
    }
}
