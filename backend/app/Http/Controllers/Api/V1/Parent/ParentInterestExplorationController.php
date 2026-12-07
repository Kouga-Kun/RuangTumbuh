<?php

namespace App\Http\Controllers\Api\V1\Parent;

use App\Http\Controllers\Controller;
use App\Models\ChildProfile;
use App\Models\InterestExplorationSession;
use App\Services\InterestExplorationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;

class ParentInterestExplorationController extends Controller
{
    public function __construct(
        private readonly InterestExplorationService $service,
    ) {
    }

    public function summary(Request $request, ChildProfile $child): JsonResponse
    {
        Gate::authorize('view', $child);

        $rawBand = $request->query('grade_band');
        $band = is_string($rawBand) && trim($rawBand) !== '' ? trim($rawBand) : null;

        return response()->json([
            'success' => true,
            'data' => $this->service->getParentSummary($child, $band),
        ]);
    }

    public function sessionDetail(ChildProfile $child, InterestExplorationSession $session): JsonResponse
    {
        Gate::authorize('view', $child);

        return response()->json([
            'success' => true,
            'data' => $this->service->getParentSessionDetail($child, $session),
        ]);
    }
}
