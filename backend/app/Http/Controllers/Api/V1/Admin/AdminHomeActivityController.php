<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\HomeActivityTemplate;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class AdminHomeActivityController extends Controller
{
    private const INTEREST_CODES = ['NATURE', 'ART', 'LOGIC', 'STORY', 'SOCIAL', 'MAKER'];
    private const SKILL_DOMAINS = ['NUMERACY', 'LITERACY', 'LOGIC', 'SPATIAL'];

    public function __construct(private readonly AuditLogService $auditLog)
    {
    }

    public function index(Request $request): JsonResponse
    {
        $category = $request->query('category_code');
        $gradeBand = $request->query('grade_band');
        $isActive = $request->query('is_active');
        $search = trim((string) $request->query('search', ''));

        $items = HomeActivityTemplate::query()
            ->when($category, fn ($q) => $q->where('category_code', $category))
            ->when($gradeBand, fn ($q) => $q->where('grade_band', $gradeBand))
            ->when($isActive !== null && $isActive !== '', fn ($q) => $q->where('is_active', filter_var($isActive, FILTER_VALIDATE_BOOLEAN)))
            ->when($search !== '', function ($q) use ($search) {
                $q->where(function ($sub) use ($search) {
                    $sub->where('title', 'like', "%{$search}%")
                        ->orWhere('short_description', 'like', "%{$search}%")
                        ->orWhere('category_name', 'like', "%{$search}%")
                        ->orWhere('code', 'like', "%{$search}%");
                });
            })
            ->orderBy('category_code')
            ->orderBy('grade_band')
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get();

        $coverage = HomeActivityTemplate::where('is_active', true)
            ->selectRaw('grade_band, COUNT(*) as total')
            ->groupBy('grade_band')
            ->pluck('total', 'grade_band');

        return response()->json([
            'success' => true,
            'data' => $items,
            'meta' => [
                'categories' => array_values(HomeActivityTemplate::CATEGORIES),
                'active_count_by_band' => [
                    '1-2' => (int) ($coverage['1-2'] ?? 0),
                    '3-4' => (int) ($coverage['3-4'] ?? 0),
                    '5-6' => (int) ($coverage['5-6'] ?? 0),
                ],
                'total_items' => $items->count(),
            ],
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $this->validatePayload($request, false);
        $catCode = $validated['category_code'];
        $bandSlug = str_replace('-', '', $validated['grade_band']);
        $code = ! empty($validated['code'])
            ? Str::upper(trim($validated['code']))
            : 'HOME_'.Str::upper(Str::substr($catCode, 0, 5))."_{$bandSlug}_".Str::upper(Str::random(4));

        if (HomeActivityTemplate::withTrashed()->where('code', $code)->exists()) {
            $code .= '_'.Str::upper(Str::random(3));
        }

        $maxSort = (int) HomeActivityTemplate::where('category_code', $catCode)
            ->where('grade_band', $validated['grade_band'])
            ->max('sort_order');

        $template = HomeActivityTemplate::create(array_merge($validated, [
            'code' => $code,
            'category_name' => HomeActivityTemplate::categoryNameFor($catCode),
            'primary_interest_codes' => $validated['primary_interest_codes']
                ?? HomeActivityTemplate::CATEGORIES[$catCode]['default_interests'],
            'primary_skill_domains' => $validated['primary_skill_domains']
                ?? HomeActivityTemplate::CATEGORIES[$catCode]['default_skills'],
            'sort_order' => $validated['sort_order'] ?? ($maxSort + 1),
            'is_active' => (bool) ($validated['is_active'] ?? true),
            'created_by' => $request->user()->id,
        ]));

        $this->auditLog->log(
            $request->user(),
            'home_activity.created',
            'HomeActivityTemplate',
            $template->id,
            "Menambahkan template kegiatan rumah: {$template->title} ({$template->grade_band}).",
            null,
            ['code' => $template->code, 'category_code' => $template->category_code, 'grade_band' => $template->grade_band],
            $request,
        );

        return response()->json([
            'success' => true,
            'message' => 'Template ide kegiatan rumah berhasil ditambahkan.',
            'data' => $template,
        ], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $template = HomeActivityTemplate::findOrFail($id);
        $old = [
            'title' => $template->title,
            'category_code' => $template->category_code,
            'grade_band' => $template->grade_band,
            'is_active' => $template->is_active,
        ];

        $validated = $this->validatePayload($request, true);
        if (isset($validated['category_code'])) {
            $validated['category_name'] = HomeActivityTemplate::categoryNameFor($validated['category_code']);
        }

        $template->update($validated);
        $fresh = $template->fresh();

        $this->auditLog->log(
            $request->user(),
            'home_activity.updated',
            'HomeActivityTemplate',
            $fresh->id,
            "Memperbarui template kegiatan rumah: {$fresh->title}.",
            $old,
            [
                'title' => $fresh->title,
                'category_code' => $fresh->category_code,
                'grade_band' => $fresh->grade_band,
                'is_active' => $fresh->is_active,
            ],
            $request,
        );

        return response()->json([
            'success' => true,
            'message' => 'Template ide kegiatan rumah diperbarui.',
            'data' => $fresh,
        ]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $template = HomeActivityTemplate::findOrFail($id);
        $template->update(['is_active' => false]);
        $template->delete();

        $this->auditLog->log(
            $request->user(),
            'home_activity.archived',
            'HomeActivityTemplate',
            $template->id,
            "Mengarsipkan template kegiatan rumah: {$template->title}.",
            null,
            null,
            $request,
        );

        return response()->json([
            'success' => true,
            'message' => 'Template ide kegiatan rumah diarsipkan.',
        ]);
    }

    private function validatePayload(Request $request, bool $isUpdate): array
    {
        $req = $isUpdate ? ['sometimes', 'required'] : ['required'];

        return $request->validate([
            'code' => ['nullable', 'string', 'max:80'],
            'category_code' => [...$req, 'string', Rule::in(HomeActivityTemplate::categoryCodes())],
            'grade_band' => [...$req, 'string', Rule::in(['1-2', '3-4', '5-6'])],
            'title' => [...$req, 'string', 'min:4', 'max:180'],
            'short_description' => [...$req, 'string', 'min:10', 'max:350'],
            'primary_interest_codes' => ['nullable', 'array'],
            'primary_interest_codes.*' => ['string', Rule::in(self::INTEREST_CODES)],
            'primary_skill_domains' => ['nullable', 'array'],
            'primary_skill_domains.*' => ['string', Rule::in(self::SKILL_DOMAINS)],
            'potentials_explored' => [...$req, 'array', 'min:1', 'max:8'],
            'potentials_explored.*' => ['required', 'string', 'max:100'],
            'benefit_explanation' => [...$req, 'string', 'min:15'],
            'materials' => [...$req, 'array', 'min:1', 'max:12'],
            'materials.*' => ['required', 'string', 'max:200'],
            'steps' => [...$req, 'array', 'min:3', 'max:7'],
            'steps.*' => ['required', 'string', 'max:350'],
            'duration_label' => [...$req, 'string', 'max:80'],
            'parent_role' => [...$req, 'array', 'min:1', 'max:8'],
            'parent_role.*' => ['required', 'string', 'max:280'],
            'observation_points' => [...$req, 'array', 'min:1', 'max:8'],
            'observation_points.*' => ['required', 'string', 'max:280'],
            'safety_notes' => [...$req, 'string', 'min:10'],
            'default_reason' => [...$req, 'string', 'min:10'],
            'sort_order' => ['nullable', 'integer', 'min:1', 'max:999'],
            'is_active' => ['sometimes', 'boolean'],
        ]);
    }
}
