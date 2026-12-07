<?php

namespace App\Http\Controllers\Api\V1\Child;

use App\Http\Controllers\Controller;
use App\Models\ChildProfile;
use App\Models\InterestExplorationQuestion;
use App\Models\InterestExplorationSession;
use App\Models\InterestExplorationSnapshot;
use App\Services\InterestExplorationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\Rule;

class ChildInterestExplorationController extends Controller
{
    public function __construct(
        private readonly InterestExplorationService $service,
    ) {
    }

    public function overview(ChildProfile $child): JsonResponse
    {
        Gate::authorize('view', $child);

        return response()->json([
            'success' => true,
            'data' => $this->service->getChildOverview($child),
        ]);
    }

    public function startSession(Request $request, ChildProfile $child): JsonResponse
    {
        Gate::authorize('view', $child);

        // Explicitly disallow frontend from supplying grade_band/grade_level override
        $validated = $request->validate([
            'force_new' => ['nullable', 'boolean'],
            'idempotency_key' => ['nullable', 'string', 'max:100'],
        ]);

        $started = $this->service->startSession($child, $validated);
        /** @var InterestExplorationSession $session */
        $session = $started['session'];
        $resumed = $started['resumed'];

        if ($session->status === InterestExplorationSession::STATUS_COMPLETED && $session->snapshot) {
            return response()->json([
                'success' => true,
                'message' => 'Sesi ini sudah selesai.',
                'data' => [
                    'resumed' => true,
                    'completed' => true,
                    'result' => $this->service->formatKidSnapshotResult($child, $session->snapshot),
                ],
            ]);
        }

        return response()->json([
            'success' => true,
            'message' => $resumed
                ? 'Melanjutkan sesi Kenali Minatku yang belum selesai.'
                : 'Sesi Kenali Minatku siap dimulai!',
            'data' => [
                'resumed' => $resumed,
                'completed' => false,
                'session' => $this->service->formatKidSessionPayload($session),
            ],
        ], $resumed ? 200 : 201);
    }

    public function showSession(ChildProfile $child, InterestExplorationSession $session): JsonResponse
    {
        Gate::authorize('view', $child);
        $this->service->assertSessionOwnership($child, $session);

        if ($session->status === InterestExplorationSession::STATUS_COMPLETED) {
            $snap = $session->snapshot;

            return response()->json([
                'success' => true,
                'data' => [
                    'completed' => true,
                    'status' => $session->status,
                    'result' => $snap ? $this->service->formatKidSnapshotResult($child, $snap) : null,
                ],
            ]);
        }

        return response()->json([
            'success' => true,
            'data' => [
                'completed' => false,
                'status' => $session->status,
                'session' => $this->service->formatKidSessionPayload($session),
            ],
        ]);
    }

    public function saveAnswers(Request $request, ChildProfile $child, InterestExplorationSession $session): JsonResponse
    {
        Gate::authorize('view', $child);

        // Strictly accept ONLY question_id & response_code; ignore any client-supplied score/weight!
        $validated = $request->validate([
            'answers' => ['required', 'array', 'min:1', 'max:20'],
            'answers.*.question_id' => ['required', 'integer', 'min:1'],
            'answers.*.response_code' => [
                'required',
                'string',
                Rule::in(InterestExplorationQuestion::allowedResponseCodes()),
            ],
            'current_question_index' => ['nullable', 'integer', 'min:0'],
        ]);

        $updated = $this->service->saveAnswers(
            $child,
            $session,
            $validated['answers'],
            $validated['current_question_index'] ?? null
        );

        return response()->json([
            'success' => true,
            'message' => 'Pilihanmu sudah tersimpan!',
            'data' => [
                'session_id' => $updated->id,
                'status' => $updated->status,
                'answered_count' => $updated->answered_count,
                'total_questions' => $updated->total_questions,
                'current_question_index' => $updated->current_question_index,
                'last_saved_at' => $updated->last_saved_at?->toIso8601String(),
                'answers' => $updated->answers->map(fn ($a) => [
                    'question_id' => $a->question_id,
                    'question_order' => (int) $a->question_order,
                    'response_code' => $a->response_code,
                    'response_label' => $a->response_label_snapshot,
                ])->values(),
            ],
        ]);
    }

    public function submitSession(ChildProfile $child, InterestExplorationSession $session): JsonResponse
    {
        Gate::authorize('view', $child);

        $snapshot = $this->service->submitSession($child, $session);

        return response()->json([
            'success' => true,
            'message' => 'Hebat! Sesi Kenali Minatku selesai!',
            'data' => $this->service->formatKidSnapshotResult($child->fresh(), $snapshot),
        ]);
    }

    public function latestResult(ChildProfile $child): JsonResponse
    {
        Gate::authorize('view', $child);

        $band = $this->service->resolveAuthoritativeGradeBand($child);
        $snap = InterestExplorationSnapshot::query()
            ->where('child_profile_id', $child->id)
            ->where('grade_band_snapshot', $band)
            ->latest('calculated_at')
            ->latest('id')
            ->first();

        return response()->json([
            'success' => true,
            'data' => $snap ? $this->service->formatKidSnapshotResult($child, $snap) : null,
        ]);
    }

    public function sessionResult(ChildProfile $child, InterestExplorationSession $session): JsonResponse
    {
        Gate::authorize('view', $child);
        $this->service->assertSessionOwnership($child, $session);

        if ($session->status !== InterestExplorationSession::STATUS_COMPLETED || ! $session->snapshot) {
            return response()->json([
                'success' => false,
                'message' => 'Hasil eksplorasi tersedia setelah seluruh pertanyaan sesi selesai dijawab.',
            ], 422);
        }

        return response()->json([
            'success' => true,
            'data' => $this->service->formatKidSnapshotResult($child, $session->snapshot),
        ]);
    }

    public function history(ChildProfile $child): JsonResponse
    {
        Gate::authorize('view', $child);

        $band = $this->service->resolveAuthoritativeGradeBand($child);
        $sessions = InterestExplorationSession::query()
            ->where('child_profile_id', $child->id)
            ->where('status', InterestExplorationSession::STATUS_COMPLETED)
            ->latest('completed_at')
            ->latest('id')
            ->limit(30)
            ->get()
            ->map(fn (InterestExplorationSession $s) => [
                'id' => $s->id,
                'grade_level' => $s->grade_level_snapshot,
                'grade_band' => $s->grade_band_snapshot,
                'is_previous_band' => $s->grade_band_snapshot !== $band,
                'cycle_number' => $s->cycle_number,
                'session_in_cycle' => $s->session_in_cycle,
                'total_questions' => $s->total_questions,
                'answered_count' => $s->answered_count,
                'unknown_count' => $s->null_answered_count,
                'stars_earned' => $s->stars_earned,
                'completed_at' => $s->completed_at?->toIso8601String(),
            ])
            ->values();

        return response()->json([
            'success' => true,
            'data' => [
                'child_profile_id' => $child->id,
                'current_grade_band' => $band,
                'sessions' => $sessions,
            ],
        ]);
    }
}
