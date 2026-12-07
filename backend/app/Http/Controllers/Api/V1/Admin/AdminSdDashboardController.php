<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Services\SdAnalyticsService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AdminSdDashboardController extends Controller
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
}
