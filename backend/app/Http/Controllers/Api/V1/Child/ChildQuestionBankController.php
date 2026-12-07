<?php

namespace App\Http\Controllers\Api\V1\Child;

use App\Http\Controllers\Controller;
use App\Models\AbilityBankQuestion;
use App\Models\AbilityBankSession;
use App\Models\ChildProfile;
use App\Services\AbilityQuestionBankService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\Rule;

class ChildQuestionBankController extends Controller
{
    public function __construct(
        private readonly AbilityQuestionBankService $service,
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

        $validated = $request->validate([
            'question_count' => [
                'nullable',
                'integer',
                'min:' . AbilityQuestionBankService::MIN_SESSION_QUESTIONS,
                'max:' . AbilityQuestionBankService::MAX_SESSION_QUESTIONS,
            ],
            'subject' => ['nullable', 'string', 'max:80'],
            'topic' => ['nullable', 'string', 'max:160'],
            'difficulty' => ['nullable', 'string', Rule::in(AbilityBankQuestion::ALLOWED_DIFFICULTIES)],
            'subject_distribution' => ['nullable', 'array'],
            'subject_distribution.*' => ['integer', 'min:1', 'max:' . AbilityQuestionBankService::MAX_SESSION_QUESTIONS],
            'allow_repeat' => ['nullable', 'boolean'],
            'force_new' => ['nullable', 'boolean'],
            'idempotency_key' => ['nullable', 'string', 'max:100'],
        ]);

        $started = $this->service->startSession($child, $validated);
        /** @var AbilityBankSession $session */
        $session = $started['session'];
        $resumed = $started['resumed'];

        $payload = $session->status === AbilityBankSession::STATUS_COMPLETED
            ? $this->service->formatCompletedSessionResult($session)
            : $this->service->formatInProgressSessionPayload($session);

        return response()->json([
            'success' => true,
            'message' => $resumed
                ? 'Melanjutkan sesi latihan yang belum selesai.'
                : 'Sesi latihan berhasil dimulai!',
            'data' => [
                'resumed' => $resumed,
                'session' => $payload,
            ],
        ], $resumed ? 200 : 201);
    }

    public function showSession(ChildProfile $child, AbilityBankSession $session): JsonResponse
    {
        Gate::authorize('view', $child);
        $this->service->assertSessionOwnership($child, $session);

        if ($session->status === AbilityBankSession::STATUS_COMPLETED) {
            return response()->json([
                'success' => true,
                'data' => $this->service->formatCompletedSessionResult($session),
            ]);
        }

        if ($session->status === AbilityBankSession::STATUS_ABANDONED) {
            return response()->json([
                'success' => true,
                'data' => $this->service->formatSessionSummary($session),
            ]);
        }

        return response()->json([
            'success' => true,
            'data' => $this->service->formatInProgressSessionPayload($session),
        ]);
    }

    public function saveAnswers(Request $request, ChildProfile $child, AbilityBankSession $session): JsonResponse
    {
        Gate::authorize('view', $child);

        // Strictly allow only question_id & selected_option; ignore any client-tampered score/is_correct
        $validated = $request->validate([
            'answers' => ['required', 'array', 'min:1', 'max:' . AbilityQuestionBankService::MAX_SESSION_QUESTIONS],
            'answers.*.question_id' => ['required', 'integer', 'min:1'],
            'answers.*.selected_option' => ['required', 'string', 'size:1'],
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
            'message' => 'Jawaban tersimpan.',
            'data' => [
                'session_id' => $updated->id,
                'status' => $updated->status,
                'answered_count' => $updated->answered_count,
                'question_count' => $updated->question_count_actual,
                'current_question_index' => $updated->current_question_index,
                'last_saved_at' => $updated->last_saved_at?->toIso8601String(),
                'answers' => $updated->answers->map(fn ($a) => [
                    'question_id' => $a->question_id,
                    'question_order' => (int) $a->question_order,
                    'selected_option' => $a->selected_option,
                ])->values(),
            ],
        ]);
    }

    public function submitSession(ChildProfile $child, AbilityBankSession $session): JsonResponse
    {
        Gate::authorize('view', $child);

        $completed = $this->service->submitSession($child, $session);

        return response()->json([
            'success' => true,
            'message' => 'Sesi latihan selesai dan dinilai!',
            'data' => $this->service->formatCompletedSessionResult($completed, includeReview: true),
        ]);
    }

    public function history(Request $request, ChildProfile $child): JsonResponse
    {
        Gate::authorize('view', $child);

        $limit = max(1, min(50, (int) $request->integer('limit', 20)));
        $sessions = AbilityBankSession::query()
            ->where('child_profile_id', $child->id)
            ->where('status', AbilityBankSession::STATUS_COMPLETED)
            ->latest('completed_at')
            ->limit($limit)
            ->get()
            ->map(fn (AbilityBankSession $s) => $this->service->formatSessionSummary($s))
            ->values();

        return response()->json([
            'success' => true,
            'data' => [
                'child_profile_id' => $child->id,
                'grade_level' => $child->grade_level,
                'sessions' => $sessions,
            ],
        ]);
    }

    public function result(ChildProfile $child, AbilityBankSession $session): JsonResponse
    {
        Gate::authorize('view', $child);
        $this->service->assertSessionOwnership($child, $session);

        return response()->json([
            'success' => true,
            'data' => $this->service->formatCompletedSessionResult($session, includeReview: true),
        ]);
    }
}
