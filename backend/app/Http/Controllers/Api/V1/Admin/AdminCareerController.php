<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Career;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class AdminCareerController extends Controller
{
    public function __construct(private readonly AuditLogService $auditLog)
    {
    }

    public function index(Request $request): JsonResponse
    {
        $search = trim((string) $request->query('search', ''));
        $category = $request->query('category');
        $interestCategoryId = $request->query('interest_category_id')
            ? (int) $request->query('interest_category_id')
            : null;
        $kidVisibleOnly = $request->query('is_kid_visible');
        $perPage = min(200, max(10, (int) $request->query('per_page', 20)));

        $paginated = Career::query()
            ->with(['interestCategories:id,code,name,kid_label'])
            ->when($search !== '', function ($q) use ($search) {
                $q->where(function ($sub) use ($search) {
                    $sub->where('title', 'like', "%{$search}%")
                        ->orWhere('kid_friendly_title', 'like', "%{$search}%")
                        ->orWhere('category', 'like', "%{$search}%")
                        ->orWhereHas('interestCategories', fn ($c) => $c->where('name', 'like', "%{$search}%")->orWhere('kid_label', 'like', "%{$search}%"));
                });
            })
            ->when($category, fn ($q) => $q->where('category', $category))
            ->when($interestCategoryId, fn ($q) => $q->whereHas('interestCategories', fn ($c) => $c->where('interest_categories.id', $interestCategoryId)))
            ->when($kidVisibleOnly !== null && $kidVisibleOnly !== '', fn ($q) => $q->where('is_kid_visible', filter_var($kidVisibleOnly, FILTER_VALIDATE_BOOLEAN)))
            ->orderBy('title')
            ->paginate($perPage);

        return response()->json([
            'success' => true,
            'data' => $paginated->items(),
            'meta' => [
                'current_page' => $paginated->currentPage(),
                'last_page' => $paginated->lastPage(),
                'per_page' => $paginated->perPage(),
                'total' => $paginated->total(),
            ],
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'title' => ['required', 'string', 'min:2', 'max:180'],
            'kid_friendly_title' => ['nullable', 'string', 'max:180'],
            'category' => ['required', 'string', 'max:100'],
            'description' => ['required', 'string'],
            'kid_friendly_description' => ['nullable', 'string'],
            'kid_fun_facts' => ['nullable', 'array'],
            'kid_daily_activities' => ['nullable', 'array'],
            'illustration_key' => ['nullable', 'string', 'max:60'],
            'min_grade_level' => ['nullable', 'integer', 'min:1', 'max:6'],
            'is_kid_visible' => ['sometimes', 'boolean'],
            'responsibilities' => ['nullable', 'array'],
            'required_skills' => ['nullable', 'array'],
            'education_requirements' => ['nullable', 'string'],
            'career_path' => ['nullable', 'array'],
            'growth_outlook' => ['nullable', 'string'],
            'is_active' => ['boolean'],
            'interest_category_ids' => ['nullable', 'array'],
            'interest_category_ids.*' => ['integer', 'exists:interest_categories,id'],
        ]);

        $slug = Str::slug($validated['title']);
        if (Career::withTrashed()->where('slug', $slug)->exists()) {
            $slug .= '-'.Str::lower(Str::random(4));
        }

        $career = Career::create(array_merge(
            collect($validated)->except(['interest_category_ids'])->all(),
            ['slug' => $slug, 'is_active' => $validated['is_active'] ?? true]
        ));

        if (! empty($validated['interest_category_ids'])) {
            $career->interestCategories()->sync($validated['interest_category_ids']);
        }

        $this->auditLog->log(
            $request->user(),
            'career.created',
            'Career',
            $career->id,
            "Menambahkan profesi baru: {$career->title}.",
            null,
            $career->only(['title', 'category', 'is_active']),
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Profesi berhasil ditambahkan.',
            'data' => $career->load(['interestCategories:id,code,name,kid_label']),
        ], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $career = Career::findOrFail($id);

        $validated = $request->validate([
            'title' => ['sometimes', 'required', 'string', 'min:2', 'max:180'],
            'kid_friendly_title' => ['nullable', 'string', 'max:180'],
            'category' => ['sometimes', 'required', 'string', 'max:100'],
            'description' => ['sometimes', 'required', 'string'],
            'kid_friendly_description' => ['nullable', 'string'],
            'kid_fun_facts' => ['nullable', 'array'],
            'kid_daily_activities' => ['nullable', 'array'],
            'illustration_key' => ['nullable', 'string', 'max:60'],
            'min_grade_level' => ['nullable', 'integer', 'min:1', 'max:6'],
            'is_kid_visible' => ['sometimes', 'boolean'],
            'responsibilities' => ['nullable', 'array'],
            'required_skills' => ['nullable', 'array'],
            'education_requirements' => ['nullable', 'string'],
            'career_path' => ['nullable', 'array'],
            'growth_outlook' => ['nullable', 'string'],
            'is_active' => ['sometimes', 'boolean'],
            'interest_category_ids' => ['nullable', 'array'],
            'interest_category_ids.*' => ['integer', 'exists:interest_categories,id'],
        ]);

        $oldValues = $career->only(['title', 'kid_friendly_title', 'category', 'is_active', 'is_kid_visible']);
        $career->update(collect($validated)->except(['interest_category_ids'])->all());

        if (array_key_exists('interest_category_ids', $validated)) {
            $career->interestCategories()->sync($validated['interest_category_ids'] ?? []);
        }

        $this->auditLog->log(
            $request->user(),
            'career.updated',
            'Career',
            $career->id,
            "Memperbarui profesi {$career->title}.",
            $oldValues,
            $career->only(['title', 'category', 'is_active']),
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Profesi berhasil diperbarui.',
            'data' => $career->fresh()->load(['interestCategories:id,code,name,kid_label']),
        ]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $career = Career::findOrFail($id);
        $career->update(['is_active' => false]);
        $career->delete();

        $this->auditLog->log(
            $request->user(),
            'career.archived',
            'Career',
            $career->id,
            "Mengarsipkan profesi {$career->title}.",
            ['is_active' => true],
            ['is_active' => false],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Profesi berhasil diarsipkan.',
        ]);
    }
}
