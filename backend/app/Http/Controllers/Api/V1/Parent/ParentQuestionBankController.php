<?php

namespace App\Http\Controllers\Api\V1\Parent;

use App\Http\Controllers\Controller;
use App\Models\AbilityBankSession;
use App\Models\ChildProfile;
use App\Services\AbilityQuestionBankService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;

class ParentQuestionBankController extends Controller
{
    public function __construct(
        private readonly AbilityQuestionBankService $service,
    ) {
    }

    public function progress(Request $request, ChildProfile $child): JsonResponse
    {
        Gate::authorize('view', $child);

        $subject = $request->query('subject');
        $subjectStr = is_string($subject) && trim($subject) !== '' ? trim($subject) : null;

        return response()->json([
            'success' => true,
            'data' => $this->service->buildParentAcademicProgress($child, $subjectStr),
        ]);
    }

    public function sessionDetail(ChildProfile $child, AbilityBankSession $session): JsonResponse
    {
        Gate::authorize('view', $child);
        $this->service->assertSessionOwnership($child, $session);

        return response()->json([
            'success' => true,
            'data' => $this->service->formatCompletedSessionResult($session, includeReview: true),
        ]);
    }
}
