<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\ChildActivityResult;
use App\Models\ChildProfile;
use App\Models\User;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class AdminParentAndChildController extends Controller
{
    public function __construct(private readonly AuditLogService $auditLog)
    {
    }

    public function parents(Request $request): JsonResponse
    {
        $search = trim((string) $request->query('search', ''));
        $status = $request->query('status');
        $perPage = min(50, max(10, (int) $request->query('per_page', 15)));

        $paginated = User::where('role', User::ROLE_PARENT)
            ->with('parentProfile')
            ->withCount(['childProfiles', 'parentalConsents'])
            ->when($search !== '', function ($q) use ($search) {
                $q->where(function ($sub) use ($search) {
                    $sub->where('name', 'like', "%{$search}%")
                        ->orWhere('email', 'like', "%{$search}%");
                });
            })
            ->when($status, fn ($q) => $q->where('status', $status))
            ->latest()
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

    public function parentDetail(int $id): JsonResponse
    {
        $parent = User::where('role', User::ROLE_PARENT)
            ->with([
                'parentProfile',
                'childProfiles' => fn ($q) => $q->withCount(['activityResults', 'achievements']),
                'parentalConsents',
            ])
            ->findOrFail($id);

        return response()->json([
            'success' => true,
            'data' => $parent,
        ]);
    }

    public function updateParentStatus(Request $request, int $id): JsonResponse
    {
        $parent = User::where('role', User::ROLE_PARENT)->findOrFail($id);

        $validated = $request->validate([
            'status' => ['required', Rule::in([User::STATUS_ACTIVE, User::STATUS_SUSPENDED])],
        ]);

        $old = $parent->status;
        $parent->update(['status' => $validated['status']]);

        if ($validated['status'] === User::STATUS_SUSPENDED) {
            $parent->tokens()->delete();
        }

        $this->auditLog->log(
            $request->user(),
            'parent.status_updated',
            'User',
            $parent->id,
            "Mengubah status akun orang tua {$parent->name} ({$parent->email}) dari {$old} menjadi {$validated['status']}.",
            ['status' => $old],
            ['status' => $validated['status']],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Status akun orang tua diperbarui.',
            'data' => $parent->fresh()->load('parentProfile'),
        ]);
    }

    public function children(Request $request): JsonResponse
    {
        $search = trim((string) $request->query('search', ''));
        $gradeBand = $request->query('grade_band');
        $gradeLevel = $request->query('grade_level');
        $perPage = min(50, max(10, (int) $request->query('per_page', 15)));

        $paginated = ChildProfile::query()
            ->with('parent:id,name,email,status')
            ->withCount(['activityResults', 'achievements', 'favoriteCareers'])
            ->when($search !== '', function ($q) use ($search) {
                $q->where(function ($sub) use ($search) {
                    $sub->where('nickname', 'like', "%{$search}%")
                        ->orWhere('school_name', 'like', "%{$search}%")
                        ->orWhereHas('parent', fn ($p) => $p->where('name', 'like', "%{$search}%")->orWhere('email', 'like', "%{$search}%"));
                });
            })
            ->when($gradeBand, fn ($q) => $q->where('grade_band', $gradeBand))
            ->when($gradeLevel, fn ($q) => $q->where('grade_level', (int) $gradeLevel))
            ->latest()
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

    public function childDetail(int $id): JsonResponse
    {
        $child = ChildProfile::with('parent:id,name,email,status')
            ->withCount(['activityResults', 'achievements', 'favoriteCareers'])
            ->findOrFail($id);

        $results = ChildActivityResult::where('child_profile_id', $child->id)
            ->with(['details', 'activity:id,title,kid_title,module_type,grade_band'])
            ->latest('calculated_at')
            ->limit(15)
            ->get();

        return response()->json([
            'success' => true,
            'data' => [
                'child' => $child,
                'results' => $results,
            ],
        ]);
    }
}
