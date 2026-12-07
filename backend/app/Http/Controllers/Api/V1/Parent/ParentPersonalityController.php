<?php

namespace App\Http\Controllers\Api\V1\Parent;

use App\Http\Controllers\Controller;
use App\Models\ChildProfile;
use App\Models\ParentPersonalityObservation;
use App\Models\PersonalityDimension;
use App\Models\PersonalityEducationMaterial;
use App\Models\PersonalityResult;
use App\Models\PersonalitySession;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\Rule;

class ParentPersonalityController extends Controller
{
    public function showChildPersonality(ChildProfile $child): JsonResponse
    {
        Gate::authorize('view', $child);

        $results = PersonalityResult::where('child_profile_id', $child->id)
            ->latest('calculated_at')
            ->limit(20)
            ->get();

        $latest = $results->first();
        if ($latest) {
            $latest->load('session.answers');
        }

        $inProgress = PersonalitySession::where('child_profile_id', $child->id)
            ->where('status', PersonalitySession::STATUS_IN_PROGRESS)
            ->withCount('answers')
            ->latest('started_at')
            ->first();

        // Pengamatan orang tua disimpan & dikirim TERPISAH dari jawaban anak
        $observations = ParentPersonalityObservation::where('child_profile_id', $child->id)
            ->where('parent_user_id', $child->parent_user_id)
            ->latest('observed_on')
            ->latest('created_at')
            ->limit(50)
            ->get()
            ->map(static fn (ParentPersonalityObservation $o) => $o->toApiArray())
            ->values();

        return response()->json([
            'success' => true,
            'data' => [
                'child' => [
                    'id' => $child->id,
                    'nickname' => $child->nickname,
                    'grade_level' => $child->grade_level,
                    'grade_band' => $child->grade_band,
                    'avatar_code' => $child->avatar_code,
                    'theme_color' => $child->theme_color,
                ],
                'has_incomplete_session' => $inProgress !== null,
                'incomplete_session' => $inProgress ? [
                    'id' => $inProgress->id,
                    'answered_count' => $inProgress->answers_count,
                    'total_questions' => count($inProgress->question_ids_snapshot ?? []),
                    'started_at' => $inProgress->started_at?->toIso8601String(),
                    'status_label' => 'Eksplorasi belum selesai — hasil lengkap baru tersedia setelah seluruh pertanyaan dijawab.',
                ] : null,
                'latest_result' => $latest?->toParentPayload(true),
                'history' => $results->map(static fn (PersonalityResult $r) => [
                    'id' => $r->id,
                    'session_id' => $r->session_id,
                    'grade_level_snapshot' => $r->grade_level_snapshot,
                    'grade_band_snapshot' => $r->grade_band_snapshot,
                    'answered_count' => $r->answered_count,
                    'social_pattern_code' => $r->social_pattern_code,
                    'social_pattern_headline' => $r->social_pattern_headline,
                    'general_summary' => $r->parent_general_summary,
                    'calculated_at' => $r->calculated_at?->toIso8601String(),
                ])->values(),
                'parent_observations' => [
                    'source_notice' => 'Catatan di bawah bersumber dari pengamatan orang tua sehari-hari, disimpan terpisah dan tidak mencampuri jawaban eksplorasi anak. Pengamatan orang tua bisa saja berbeda dengan pengalaman yang dirasakan anak.',
                    'suggested_tags' => [
                        'Lebih nyaman bermain dengan beberapa teman',
                        'Biasanya mengamati dahulu sebelum mencoba',
                        'Senang menyelesaikan proyek sederhana secara mandiri',
                        'Membutuhkan pendampingan ketika menghadapi tugas baru',
                        'Antusias bercerita saat topik disukai',
                        'Membutuhkan waktu tenang setelah kegiatan ramai',
                        'Senang bekerja sama dalam permainan kelompok',
                    ],
                    'items' => $observations,
                ],
                'disclaimer' => PersonalityResult::STANDARD_DISCLAIMER,
            ],
        ]);
    }

    public function showResultDetail(ChildProfile $child, PersonalityResult $result): JsonResponse
    {
        Gate::authorize('view', $child);

        if ((int) $result->child_profile_id !== (int) $child->id) {
            abort(404, 'Riwayat hasil eksplorasi tidak ditemukan untuk profil anak ini.');
        }

        $result->load('session.answers');

        return response()->json([
            'success' => true,
            'data' => $result->toParentPayload(true),
        ]);
    }

    public function storeObservation(Request $request, ChildProfile $child): JsonResponse
    {
        Gate::authorize('update', $child);

        $validDims = array_merge(['GENERAL'], PersonalityDimension::pluck('code')->all());
        $validated = $request->validate([
            'dimension_code' => ['nullable', 'string', Rule::in($validDims)],
            'context_setting' => ['nullable', 'string', Rule::in(ParentPersonalityObservation::VALID_CONTEXTS)],
            'observed_tags' => ['nullable', 'array', 'max:8'],
            'observed_tags.*' => ['required', 'string', 'max:140'],
            'notes' => ['nullable', 'string', 'max:1000'],
            'observed_on' => ['nullable', 'date'],
        ]);

        $tags = array_values(array_filter(array_map('trim', $validated['observed_tags'] ?? [])));
        $notes = trim((string) ($validated['notes'] ?? ''));
        if (empty($tags) && $notes === '') {
            return response()->json([
                'success' => false,
                'message' => 'Pilih minimal satu poin pengamatan atau isi catatan singkat terlebih dahulu.',
            ], 422);
        }

        $obs = ParentPersonalityObservation::create([
            'child_profile_id' => $child->id,
            'parent_user_id' => $request->user()->id,
            'dimension_code' => $validated['dimension_code'] ?? 'GENERAL',
            'context_setting' => $validated['context_setting'] ?? 'rumah',
            'observed_tags' => $tags,
            'notes' => $notes,
            'observed_on' => $validated['observed_on'] ?? now()->toDateString(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Catatan pengamatan orang tua berhasil disimpan secara terpisah dari jawaban anak.',
            'data' => $obs->toApiArray(),
        ], 201);
    }

    public function updateObservation(Request $request, ChildProfile $child, ParentPersonalityObservation $observation): JsonResponse
    {
        Gate::authorize('update', $child);

        if ((int) $observation->child_profile_id !== (int) $child->id || (int) $observation->parent_user_id !== (int) $request->user()->id) {
            abort(404, 'Catatan pengamatan tidak ditemukan.');
        }

        $validDims = array_merge(['GENERAL'], PersonalityDimension::pluck('code')->all());
        $validated = $request->validate([
            'dimension_code' => ['sometimes', 'string', Rule::in($validDims)],
            'context_setting' => ['sometimes', 'string', Rule::in(ParentPersonalityObservation::VALID_CONTEXTS)],
            'observed_tags' => ['nullable', 'array', 'max:8'],
            'observed_tags.*' => ['required', 'string', 'max:140'],
            'notes' => ['nullable', 'string', 'max:1000'],
            'observed_on' => ['nullable', 'date'],
        ]);

        $observation->update($validated);

        return response()->json([
            'success' => true,
            'message' => 'Catatan pengamatan orang tua diperbarui.',
            'data' => $observation->fresh()->toApiArray(),
        ]);
    }

    public function deleteObservation(Request $request, ChildProfile $child, ParentPersonalityObservation $observation): JsonResponse
    {
        Gate::authorize('update', $child);

        if ((int) $observation->child_profile_id !== (int) $child->id || (int) $observation->parent_user_id !== (int) $request->user()->id) {
            abort(404, 'Catatan pengamatan tidak ditemukan.');
        }

        $observation->delete();

        return response()->json([
            'success' => true,
            'message' => 'Catatan pengamatan orang tua diarsipkan.',
        ]);
    }

    public function educationMaterials(): JsonResponse
    {
        $materials = PersonalityEducationMaterial::where('is_active', true)
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get();

        $comparisonOrder = ['introvert', 'ekstrovert', 'ambivert', 'omnivert'];
        $comparisonTable = [];
        foreach ($comparisonOrder as $termKey) {
            $mat = $materials->firstWhere('term_key', $termKey);
            if ($mat) {
                $comparisonTable[] = [
                    'slug' => $mat->slug,
                    'term_key' => $mat->term_key,
                    'term_label' => ucfirst($termKey),
                    'overview' => $mat->comparison_overview ?: $mat->summary,
                    'key_note' => $mat->comparison_key_note ?: '',
                    'is_popular_term_only' => (bool) $mat->is_popular_term_only,
                ];
            }
        }

        return response()->json([
            'success' => true,
            'data' => [
                'section_title' => 'Memahami Kepribadian dan Karakter Anak',
                'section_subtitle' => 'Panduan edukatif non-diagnostik tentang kecenderungan interaksi sosial dan cara mendampingi anak SD kelas 1–6.',
                // Spektrum HANYA memuat Introvert <-> Ambivert <-> Ekstrovert (omnivert TIDAK ditaruh pada spektrum!)
                'spectrum_diagram' => [
                    'left_label' => 'Introvert',
                    'left_caption' => 'Cenderung nyaman suasana tenang, aktivitas mandiri, & kelompok kecil',
                    'center_label' => 'Campuran / Ambivert',
                    'center_caption' => 'Menikmati interaksi sosial sekaligus waktu mandiri sesuai situasi',
                    'right_label' => 'Ekstrovert',
                    'right_caption' => 'Cenderung menikmati interaksi sosial & aktivitas bersama',
                    'footnote' => 'Introversi dan ekstroversi merupakan dua ujung dari sebuah spektrum, bukan kotak terpisah. Istilah populer "omnivert" sengaja tidak ditampilkan pada spektrum ini karena bukan kategori psikologi baku.',
                ],
                'comparison_table' => $comparisonTable,
                'materials' => $materials->values(),
            ],
        ]);
    }
}
