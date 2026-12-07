<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Career;
use App\Models\InterestCategory;
use App\Models\InterestExplorationDomain;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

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
        $domainId = $request->query('domain_id')
            ? (int) $request->query('domain_id')
            : null;
        $status = (string) $request->query('status', 'all'); // all | active | inactive | archived
        $kidVisibleOnly = $request->query('is_kid_visible');
        $sort = (string) $request->query('sort', 'alphabetical');
        $perPage = min(200, max(10, (int) $request->query('per_page', 20)));

        $query = Career::query()
            ->with([
                'interestCategories:id,code,name,kid_label',
                'interestExplorationDomains:id,code,name,short_name,kid_label,domain_group,color_hex',
            ])
            ->withCount(['favoritedByChildren', 'childExplorations']);

        if ($status === 'archived') {
            $query->onlyTrashed();
        } elseif ($status === 'active') {
            $query->where('is_active', true);
        } elseif ($status === 'inactive') {
            $query->where('is_active', false);
        }

        $query
            ->when($search !== '', function ($q) use ($search) {
                $q->where(function ($sub) use ($search) {
                    $sub->where('title', 'like', "%{$search}%")
                        ->orWhere('kid_friendly_title', 'like', "%{$search}%")
                        ->orWhere('slug', 'like', "%{$search}%")
                        ->orWhere('category', 'like', "%{$search}%")
                        ->orWhere('short_description', 'like', "%{$search}%");
                });
            })
            ->when($category, fn ($q) => $q->where('category', $category))
            ->when($interestCategoryId, fn ($q) => $q->whereHas('interestCategories', fn ($c) => $c->where('interest_categories.id', $interestCategoryId)))
            ->when($domainId, fn ($q) => $q->whereHas('interestExplorationDomains', fn ($d) => $d->where('interest_exploration_domains.id', $domainId)))
            ->when($kidVisibleOnly !== null && $kidVisibleOnly !== '', fn ($q) => $q->where('is_kid_visible', filter_var($kidVisibleOnly, FILTER_VALIDATE_BOOLEAN)));

        match ($sort) {
            'category' => $query->orderBy('category')->orderBy('kid_friendly_title'),
            'newest' => $query->orderByDesc('id'),
            'favorites' => $query->orderByDesc('favorited_by_children_count')->orderBy('kid_friendly_title'),
            default => $query->orderByRaw('COALESCE(kid_friendly_title, title) ASC'),
        };

        $paginated = $query->paginate($perPage);

        $totalNonArchived = Career::count();
        $activeCount = Career::where('is_active', true)->count();
        $inactiveCount = Career::where('is_active', false)->count();
        $kidVisibleCount = Career::where('is_active', true)->where('is_kid_visible', true)->count();
        $archivedCount = Career::onlyTrashed()->count();
        $mapped11Count = Career::whereHas('interestExplorationDomains')->count();

        $categoriesInDb = Career::query()
            ->select('category', DB::raw('COUNT(*) as total'))
            ->groupBy('category')
            ->orderBy('category')
            ->get();

        return response()->json([
            'success' => true,
            'data' => collect($paginated->items())->map(fn (Career $c) => $this->formatAdminCareer($c))->values(),
            'stats' => [
                'total' => $totalNonArchived,
                'active' => $activeCount,
                'inactive' => $inactiveCount,
                'kid_visible' => $kidVisibleCount,
                'archived' => $archivedCount,
                'mapped_11_domains' => $mapped11Count,
                'unmapped_11_domains' => max(0, $totalNonArchived - $mapped11Count),
                'core_108' => Career::where('catalog_batch', 'core_108')->count(),
                'expansion_92' => Career::where('catalog_batch', 'expansion_92')->count(),
                'admin_custom' => Career::where('catalog_batch', 'admin_custom')->count(),
                'by_category' => $categoriesInDb,
            ],
            'filters' => [
                'categories' => Career::STANDARD_CATEGORIES,
                'illustration_keys' => Career::ILLUSTRATION_KEYS,
                'interest_categories' => InterestCategory::where('is_active', true)->orderBy('sort_order')->get(['id', 'code', 'name', 'kid_label']),
                'interest_domains' => InterestExplorationDomain::where('is_active', true)->orderBy('sort_order')->get(['id', 'code', 'name', 'short_name', 'kid_label', 'domain_group', 'color_hex']),
            ],
            'meta' => [
                'current_page' => $paginated->currentPage(),
                'last_page' => $paginated->lastPage(),
                'per_page' => $paginated->perPage(),
                'total' => $paginated->total(),
            ],
        ]);
    }

    public function show(int $id): JsonResponse
    {
        $career = Career::withTrashed()
            ->with([
                'interestCategories:id,code,name,kid_label',
                'interestExplorationDomains:id,code,name,short_name,kid_label,domain_group,color_hex',
            ])
            ->withCount(['favoritedByChildren', 'childExplorations'])
            ->findOrFail($id);

        return response()->json([
            'success' => true,
            'data' => $this->formatAdminCareer($career),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $this->validatePayload($request, false);

        // Validasi anti-duplikasi nama profesi & slug
        $normalizedTitle = mb_strtolower(trim($validated['title']));
        $dupTitle = Career::withTrashed()
            ->whereRaw('LOWER(TRIM(title)) = ?', [$normalizedTitle])
            ->exists();
        if ($dupTitle) {
            return response()->json([
                'success' => false,
                'message' => 'Profesi dengan nama tersebut sudah terdaftar di katalog.',
                'errors' => ['title' => ['Nama profesi sudah ada di katalog (tidak boleh duplikat).']],
            ], 422);
        }

        if (! empty($validated['kid_friendly_title'])) {
            $normKid = mb_strtolower(trim($validated['kid_friendly_title']));
            $dupKid = Career::withTrashed()
                ->whereRaw('LOWER(TRIM(kid_friendly_title)) = ?', [$normKid])
                ->exists();
            if ($dupKid) {
                return response()->json([
                    'success' => false,
                    'message' => 'Nama ramah anak profesi tersebut sudah digunakan profesi lain.',
                    'errors' => ['kid_friendly_title' => ['Nama ramah anak profesi sudah ada di katalog.']],
                ], 422);
            }
        }

        $rawSlug = ! empty($validated['slug']) ? Str::slug($validated['slug']) : Str::slug($validated['title']);
        if (Career::withTrashed()->where('slug', $rawSlug)->exists()) {
            return response()->json([
                'success' => false,
                'message' => 'Slug profesi sudah digunakan. Gunakan nama atau slug unik.',
                'errors' => ['slug' => ["Slug '{$rawSlug}' sudah terdaftar di katalog."]],
            ], 422);
        }

        $data = $this->extractCareerAttributes($validated);
        $data['slug'] = $rawSlug;
        $data['is_active'] = $validated['is_active'] ?? true;
        $data['is_kid_visible'] = $validated['is_kid_visible'] ?? true;
        $data['catalog_batch'] = 'admin_custom';

        $career = Career::create($data);
        $this->syncRelations($career, $validated, true);

        $this->auditLog->log(
            $request->user(),
            'career.created',
            'Career',
            $career->id,
            "Menambahkan profesi baru: {$career->title}.",
            null,
            $career->only(['slug', 'title', 'category', 'is_active', 'is_kid_visible']),
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Profesi berhasil ditambahkan.',
            'data' => $this->formatAdminCareer(
                $career->load([
                    'interestCategories:id,code,name,kid_label',
                    'interestExplorationDomains:id,code,name,short_name,kid_label,domain_group,color_hex',
                ])->loadCount(['favoritedByChildren', 'childExplorations'])
            ),
        ], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $career = Career::withTrashed()->findOrFail($id);
        $validated = $this->validatePayload($request, true, $career->id);

        if (isset($validated['title'])) {
            $normTitle = mb_strtolower(trim($validated['title']));
            $dup = Career::withTrashed()
                ->where('id', '!=', $career->id)
                ->whereRaw('LOWER(TRIM(title)) = ?', [$normTitle])
                ->exists();
            if ($dup) {
                return response()->json([
                    'success' => false,
                    'message' => 'Nama profesi sudah digunakan oleh data lain.',
                    'errors' => ['title' => ['Nama profesi sudah terdaftar (duplikat).']],
                ], 422);
            }
        }

        if (! empty($validated['kid_friendly_title'])) {
            $normKid = mb_strtolower(trim($validated['kid_friendly_title']));
            $dupKid = Career::withTrashed()
                ->where('id', '!=', $career->id)
                ->whereRaw('LOWER(TRIM(kid_friendly_title)) = ?', [$normKid])
                ->exists();
            if ($dupKid) {
                return response()->json([
                    'success' => false,
                    'message' => 'Nama ramah anak sudah digunakan oleh profesi lain.',
                    'errors' => ['kid_friendly_title' => ['Nama ramah anak sudah terdaftar (duplikat).']],
                ], 422);
            }
        }

        if (isset($validated['slug']) && trim($validated['slug']) !== '') {
            $slug = Str::slug($validated['slug']);
            $dupSlug = Career::withTrashed()->where('id', '!=', $career->id)->where('slug', $slug)->exists();
            if ($dupSlug) {
                return response()->json([
                    'success' => false,
                    'message' => 'Slug profesi sudah digunakan oleh data lain.',
                    'errors' => ['slug' => ["Slug '{$slug}' sudah terdaftar."]],
                ], 422);
            }
            $validated['slug'] = $slug;
        }

        $oldValues = $career->only(['title', 'kid_friendly_title', 'category', 'is_active', 'is_kid_visible']);
        $career->update($this->extractCareerAttributes($validated));
        $this->syncRelations($career, $validated, false);

        $this->auditLog->log(
            $request->user(),
            'career.updated',
            'Career',
            $career->id,
            "Memperbarui profesi {$career->title}.",
            $oldValues,
            $career->only(['title', 'kid_friendly_title', 'category', 'is_active', 'is_kid_visible']),
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Profesi berhasil diperbarui.',
            'data' => $this->formatAdminCareer(
                $career->fresh()->load([
                    'interestCategories:id,code,name,kid_label',
                    'interestExplorationDomains:id,code,name,short_name,kid_label,domain_group,color_hex',
                ])->loadCount(['favoritedByChildren', 'childExplorations'])
            ),
        ]);
    }

    /**
     * Mengaktifkan/menonaktifkan profesi atau visibilitas anak tanpa menghapus riwayat favorit anak.
     */
    public function updateStatus(Request $request, int $id): JsonResponse
    {
        $career = Career::withTrashed()->findOrFail($id);
        $validated = $request->validate([
            'is_active' => ['sometimes', 'boolean'],
            'is_kid_visible' => ['sometimes', 'boolean'],
            'restore' => ['sometimes', 'boolean'],
        ]);

        $old = [
            'is_active' => $career->is_active,
            'is_kid_visible' => $career->is_kid_visible,
            'archived' => $career->trashed(),
        ];

        if (($validated['restore'] ?? false) && $career->trashed()) {
            $career->restore();
        }
        $updates = [];
        if (array_key_exists('is_active', $validated)) {
            $updates['is_active'] = (bool) $validated['is_active'];
        }
        if (array_key_exists('is_kid_visible', $validated)) {
            $updates['is_kid_visible'] = (bool) $validated['is_kid_visible'];
        }
        if ($updates !== []) {
            $career->update($updates);
        }

        $this->auditLog->log(
            $request->user(),
            'career.status_updated',
            'Career',
            $career->id,
            "Mengubah status profesi {$career->title}.",
            $old,
            [
                'is_active' => $career->is_active,
                'is_kid_visible' => $career->is_kid_visible,
                'archived' => $career->trashed(),
            ],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Status profesi berhasil diperbarui (riwayat favorit anak tetap aman).',
            'data' => $this->formatAdminCareer(
                $career->fresh()->load([
                    'interestCategories:id,code,name,kid_label',
                    'interestExplorationDomains:id,code,name,short_name,kid_label,domain_group,color_hex',
                ])->loadCount(['favoritedByChildren', 'childExplorations'])
            ),
        ]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        // Soft-delete / arsip (TIDAK hard delete agar relasi child_favorite_careers & histori aman!)
        $career = Career::findOrFail($id);
        $favCount = $career->favoritedByChildren()->count();
        $career->update(['is_active' => false]);
        $career->delete();

        $this->auditLog->log(
            $request->user(),
            'career.archived',
            'Career',
            $career->id,
            "Mengarsipkan profesi {$career->title} (tersimpan oleh {$favCount} favorit anak; histori tetap dipertahankan).",
            ['is_active' => true],
            ['is_active' => false, 'archived' => true],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => $favCount > 0
                ? "Profesi diarsipkan dengan aman. Riwayat {$favCount} favorit anak tetap terjaga."
                : 'Profesi berhasil diarsipkan.',
        ]);
    }

    private function validatePayload(Request $request, bool $isUpdate, ?int $ignoreId = null): array
    {
        $req = $isUpdate ? ['sometimes', 'required'] : ['required'];

        return $request->validate([
            'slug' => [
                'nullable',
                'string',
                'max:160',
                Rule::unique('careers', 'slug')->ignore($ignoreId),
            ],
            'title' => array_merge($req, ['string', 'min:2', 'max:180']),
            'kid_friendly_title' => ['nullable', 'string', 'min:2', 'max:180'],
            'category' => array_merge($req, ['string', 'max:100']),
            'secondary_categories' => ['nullable', 'array', 'max:4'],
            'secondary_categories.*' => ['string', 'max:100'],
            'description' => array_merge($req, ['string', 'min:10']),
            'kid_friendly_description' => ['nullable', 'string'],
            'short_description' => ['nullable', 'string', 'max:320'],
            'purpose' => ['nullable', 'string'],
            'who_they_help' => ['nullable', 'string', 'max:255'],
            'workplace' => ['nullable', 'string', 'max:255'],
            'work_environment_examples' => ['nullable', 'array'],
            'work_environment_examples.*' => ['string', 'max:160'],
            'tools_used' => ['nullable', 'array'],
            'tools_used.*' => ['string', 'max:160'],
            'kid_fun_facts' => ['nullable', 'array'],
            'kid_fun_facts.*' => ['string', 'max:400'],
            'kid_daily_activities' => ['nullable', 'array'],
            'kid_daily_activities.*' => ['string', 'max:300'],
            'exploration_activities' => ['nullable', 'array'],
            'exploration_activities.*.key' => ['nullable', 'string', 'max:40'],
            'exploration_activities.*.title' => ['required_with:exploration_activities', 'string', 'max:160'],
            'exploration_activities.*.description' => ['required_with:exploration_activities', 'string', 'max:600'],
            'exploration_activities.*.materials' => ['nullable', 'array'],
            'exploration_activities.*.materials.*' => ['string', 'max:120'],
            'exploration_activities.*.requires_adult_supervision' => ['nullable', 'boolean'],
            'exploration_activities.*.safety_note' => ['nullable', 'string', 'max:400'],
            'exploration_activities.*.grade_bands' => ['nullable', 'array'],
            'grade_band_content' => ['nullable', 'array'],
            'illustration_key' => ['nullable', 'string', 'max:60'],
            'image_url' => ['nullable', 'url', 'max:500'],
            'min_grade_level' => ['nullable', 'integer', 'min:1', 'max:6'],
            'is_kid_visible' => ['sometimes', 'boolean'],
            'responsibilities' => ['nullable', 'array'],
            'required_skills' => ['nullable', 'array'],
            'soft_skills' => ['nullable', 'array'],
            'related_subjects' => ['nullable', 'array'],
            'related_subjects.*' => ['string', 'max:80'],
            'education_requirements' => ['nullable', 'string'],
            'career_path' => ['nullable', 'array'],
            'growth_outlook' => ['nullable', 'string'],
            'is_active' => ['sometimes', 'boolean'],
            'interest_category_ids' => ['nullable', 'array'],
            'interest_category_ids.*' => ['integer', 'exists:interest_categories,id'],
            'domain_ids' => ['nullable', 'array'],
            'domain_ids.*' => ['integer', 'exists:interest_exploration_domains,id'],
            'domain_mappings' => ['nullable', 'array'],
            'domain_mappings.*.domain_id' => ['required_with:domain_mappings', 'integer', 'exists:interest_exploration_domains,id'],
            'domain_mappings.*.relevance_weight' => ['nullable', 'integer', 'min:1', 'max:3'],
        ]);
    }

    private function extractCareerAttributes(array $validated): array
    {
        return collect($validated)
            ->except(['interest_category_ids', 'domain_ids', 'domain_mappings'])
            ->all();
    }

    private function syncRelations(Career $career, array $validated, bool $isCreate): void
    {
        if (array_key_exists('interest_category_ids', $validated)) {
            $career->interestCategories()->sync($validated['interest_category_ids'] ?? []);
        }

        if (array_key_exists('domain_mappings', $validated)) {
            $sync = [];
            foreach ($validated['domain_mappings'] ?? [] as $m) {
                $sync[(int) $m['domain_id']] = [
                    'relevance_weight' => max(1, min(3, (int) ($m['relevance_weight'] ?? 2))),
                ];
            }
            $career->interestExplorationDomains()->sync($sync);
        } elseif (array_key_exists('domain_ids', $validated)) {
            $sync = [];
            foreach ($validated['domain_ids'] ?? [] as $did) {
                $sync[(int) $did] = ['relevance_weight' => 2];
            }
            $career->interestExplorationDomains()->sync($sync);
        } elseif ($isCreate && empty($validated['domain_mappings']) && empty($validated['domain_ids'])) {
            // Leave empty if admin deliberately omitted; stats card highlights unmapped careers clearly.
        }
    }

    private function formatAdminCareer(Career $c): array
    {
        $arr = $c->toArray();
        $arr['is_archived'] = $c->trashed();
        $arr['interest_domains'] = $c->formatDomains();
        $arr['favorites_count'] = (int) ($c->favorited_by_children_count ?? 0);
        $arr['explorations_count'] = (int) ($c->child_explorations_count ?? 0);

        return $arr;
    }
}
