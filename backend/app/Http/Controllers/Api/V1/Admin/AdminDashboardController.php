<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\AdminAuditLog;
use App\Services\SdAnalyticsService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AdminDashboardController extends Controller
{
    public function __construct(private readonly SdAnalyticsService $analytics)
    {
    }

    public function dashboard(Request $request): JsonResponse
    {
        $period = (string) $request->query('period', '30d');
        if (! in_array($period, ['7d', '30d', '90d', 'all'], true)) {
            $period = '30d';
        }

        return response()->json([
            'success' => true,
            'data' => $this->analytics->getDashboardStats($period),
        ]);
    }

    public function analytics(Request $request): JsonResponse
    {
        $period = (string) $request->query('period', '30d');
        if (! in_array($period, ['7d', '30d', '90d', 'all'], true)) {
            $period = '30d';
        }

        return response()->json([
            'success' => true,
            'data' => $this->analytics->getDashboardStats($period),
        ]);
    }

    public function auditLogs(Request $request): JsonResponse
    {
        $search = trim((string) $request->query('search', ''));
        $action = $request->query('action');
        $entityType = $request->query('entity_type');
        $perPage = min(50, max(10, (int) $request->query('per_page', 20)));

        $paginated = AdminAuditLog::query()
            ->when($search !== '', function ($q) use ($search) {
                $q->where(function ($sub) use ($search) {
                    $sub->where('actor_name', 'like', "%{$search}%")
                        ->orWhere('action', 'like', "%{$search}%")
                        ->orWhere('description', 'like', "%{$search}%")
                        ->orWhere('entity_type', 'like', "%{$search}%");
                });
            })
            ->when($action, fn ($q) => $q->where('action', $action))
            ->when($entityType, fn ($q) => $q->where('entity_type', $entityType))
            ->latest('created_at')
            ->paginate($perPage);

        return response()->json([
            'success' => true,
            'data' => $paginated->items(),
            'filters' => [
                'actions' => AdminAuditLog::distinct()->orderBy('action')->pluck('action'),
                'entity_types' => AdminAuditLog::whereNotNull('entity_type')->distinct()->orderBy('entity_type')->pluck('entity_type'),
            ],
            'meta' => [
                'current_page' => $paginated->currentPage(),
                'last_page' => $paginated->lastPage(),
                'per_page' => $paginated->perPage(),
                'total' => $paginated->total(),
            ],
        ]);
    }
}
