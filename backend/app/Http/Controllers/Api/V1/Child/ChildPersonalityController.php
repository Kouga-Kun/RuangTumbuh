<?php

namespace App\Http\Controllers\Api\V1\Child;

use App\Http\Controllers\Controller;
use App\Models\ChildProfile;
use App\Models\PersonalityAnswer;
use App\Models\PersonalityQuestion;
use App\Models\PersonalityQuestionOption;
use App\Models\PersonalityResult;
use App\Models\PersonalitySession;
use App\Services\PersonalityInterpretationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\ValidationException;

class ChildPersonalityController extends Controller
{
    public function __construct(
        private readonly PersonalityInterpretationService $service,
    ) {
    }

    public function overview(ChildProfile $child): JsonResponse
    {
        Gate::authorize('view', $child);

        $inProgress = PersonalitySession::where('child_profile_id', $child->id)
            ->where('status', PersonalitySession::STATUS_IN_PROGRESS)
            ->where('grade_band_snapshot', $child->grade_band)
            ->withCount('answers')
            ->latest('started_at')
            ->first();

        $latestResult = PersonalityResult::where('child_profile_id', $child->id)
            ->latest('calculated_at')
            ->first();

        $completedCount = PersonalityResult::where('child_profile_id', $child->id)->count();
        $activeQuestionCount = PersonalityQuestion::where('grade_band', $child->grade_band)
            ->where('is_active', true)
            ->count();

        return response()->json([
            'success' => true,
            'data' => [
                'child' => [
                    'id' => $child->id,
                    'nickname' => $child->nickname,
                    'grade_level' => $child->grade_level,
                    'grade_band' => $child->grade_band,
                    'audio_enabled' => $child->audio_enabled,
                ],
                'module_title' => 'Kenali Kepribadianku',
                'module_subtitle' => 'Ceritakan kebiasaan dan hal-hal yang membuatmu nyaman! Tidak ada jawaban benar atau salah.',
                'questions_per_session' => PersonalityInterpretationService::EXPECTED_SESSION_QUESTIONS,
                'active_questions_available' => $activeQuestionCount,
                'completed_sessions_count' => $completedCount,
                'in_progress_session' => $inProgress ? [
                    'id' => $inProgress->id,
                    'answered_count' => $inProgress->answers_count,
                    'total_questions' => count($inProgress->question_ids_snapshot ?? []),
                    'current_question_index' => $inProgress->current_question_index,
                    'started_at' => $inProgress->started_at?->toIso8601String(),
                    'last_saved_at' => $inProgress->last_saved_at?->toIso8601String(),
                ] : null,
                'latest_result' => $latestResult?->toKidPayload(),
            ],
        ]);
    }

    public function questions(ChildProfile $child): JsonResponse
    {
        Gate::authorize('view', $child);

        $questions = $this->service->selectSessionQuestions($child->grade_band);

        return response()->json([
            'success' => true,
            'data' => [
                'grade_band' => $child->grade_band,
                'count' => $questions->count(),
                'questions' => $questions->map(fn (PersonalityQuestion $q) => $this->formatKidQuestion($q))->values(),
            ],
        ]);
    }

    public function startSession(Request $request, ChildProfile $child): JsonResponse
    {
        Gate::authorize('view', $child);

        $forceNew = $request->boolean('force_new', false);
        $rawKey = $request->input('idempotency_key');
        $idempotencyKey = is_string($rawKey) && trim($rawKey) !== '' ? substr(trim($rawKey), 0, 80) : null;

        [$session, $resumed] = DB::transaction(function () use ($child, $forceNew, $idempotencyKey): array {
            if ($idempotencyKey) {
                $existingByKey = PersonalitySession::where('child_profile_id', $child->id)
                    ->where('idempotency_key', $idempotencyKey)
                    ->first();
                if ($existingByKey) {
                    return [$existingByKey, true];
                }
            }

            $existing = PersonalitySession::where('child_profile_id', $child->id)
                ->where('status', PersonalitySession::STATUS_IN_PROGRESS)
                ->where('grade_band_snapshot', $child->grade_band)
                ->lockForUpdate()
                ->latest('started_at')
                ->first();

            if ($existing) {
                if ($forceNew) {
                    $existing->update(['status' => PersonalitySession::STATUS_ABANDONED]);
                } else {
                    return [$existing, true];
                }
            }

            $questions = $this->service->selectSessionQuestions($child->grade_band);

            $created = PersonalitySession::create([
                'child_profile_id' => $child->id,
                'grade_level_snapshot' => (int) $child->grade_level,
                'grade_band_snapshot' => $child->grade_band,
                'status' => PersonalitySession::STATUS_IN_PROGRESS,
                'question_ids_snapshot' => $questions->pluck('id')->map(static fn ($id) => (int) $id)->values()->all(),
                'current_question_index' => 0,
                'idempotency_key' => $idempotencyKey,
                'started_at' => now(),
                'last_saved_at' => now(),
            ]);

            return [$created, false];
        });

        return response()->json([
            'success' => true,
            'message' => $resumed ? 'Melanjutkan eksplorasi kepribadianmu!' : 'Yuk mulai Kenali Kepribadianku!',
            'data' => $this->formatSessionPayload($session),
        ], $resumed ? 200 : 201);
    }

    public function saveAnswers(Request $request, ChildProfile $child, PersonalitySession $session): JsonResponse
    {
        Gate::authorize('view', $child);

        if ((int) $session->child_profile_id !== (int) $child->id) {
            abort(404, 'Sesi eksplorasi tidak ditemukan untuk profil anak ini.');
        }

        if ($session->status !== PersonalitySession::STATUS_IN_PROGRESS) {
            return response()->json([
                'success' => false,
                'message' => 'Sesi eksplorasi ini sudah selesai atau tidak aktif lagi.',
            ], 422);
        }

        $validated = $request->validate([
            'current_question_index' => ['nullable', 'integer', 'min:0', 'max:50'],
            'answers' => ['required', 'array', 'min:1', 'max:20'],
            'answers.*.question_id' => ['required', 'integer'],
            'answers.*.option_id' => ['required', 'integer'],
        ]);

        $allowedQuestionIds = array_map('intval', $session->question_ids_snapshot ?? []);

        DB::transaction(function () use ($session, $validated, $allowedQuestionIds): void {
            $locked = PersonalitySession::where('id', $session->id)->lockForUpdate()->firstOrFail();
            if ($locked->status !== PersonalitySession::STATUS_IN_PROGRESS) {
                throw ValidationException::withMessages([
                    'session' => ['Sesi eksplorasi sudah tidak aktif.'],
                ]);
            }

            foreach ($validated['answers'] as $item) {
                $qid = (int) $item['question_id'];
                $oid = (int) $item['option_id'];

                if (! in_array($qid, $allowedQuestionIds, true)) {
                    throw ValidationException::withMessages([
                        'answers' => ["Pertanyaan #{$qid} bukan bagian dari sesi eksplorasi ini."],
                    ]);
                }

                $question = PersonalityQuestion::withTrashed()
                    ->with('dimension:id,code')
                    ->findOrFail($qid);

                $option = PersonalityQuestionOption::withTrashed()
                    ->where('id', $oid)
                    ->where('question_id', $qid)
                    ->first();

                if (! $option) {
                    throw ValidationException::withMessages([
                        'answers' => ["Pilihan jawaban #{$oid} tidak cocok dengan pertanyaan #{$qid}."],
                    ]);
                }

                PersonalityAnswer::updateOrCreate(
                    [
                        'session_id' => $locked->id,
                        'question_id' => $qid,
                    ],
                    [
                        'option_id' => $option->id,
                        'dimension_code' => $question->dimension->code,
                        'tendency_code_snapshot' => $option->tendency_code,
                        'tendency_label_snapshot' => $option->tendency_label,
                        'social_signal_snapshot' => $option->social_spectrum_signal,
                        'question_text_snapshot' => $question->prompt_text,
                        'option_text_snapshot' => $option->option_text,
                        'behavior_summary_snapshot' => $option->behavior_summary,
                    ]
                );
            }

            $locked->update([
                'current_question_index' => $validated['current_question_index'] ?? $locked->current_question_index,
                'last_saved_at' => now(),
            ]);
        });

        $answeredCount = PersonalityAnswer::where('session_id', $session->id)->count();
        $total = count($allowedQuestionIds);

        return response()->json([
            'success' => true,
            'message' => 'Jawaban tersimpan.',
            'data' => [
                'session_id' => $session->id,
                'answered_count' => $answeredCount,
                'total_questions' => $total,
                'is_complete_ready' => $answeredCount >= $total,
            ],
        ]);
    }

    public function submitSession(ChildProfile $child, PersonalitySession $session): JsonResponse
    {
        Gate::authorize('view', $child);

        if ((int) $session->child_profile_id !== (int) $child->id) {
            abort(404, 'Sesi eksplorasi tidak ditemukan untuk profil anak ini.');
        }

        $result = $this->service->submitAndInterpret($child, $session);

        return response()->json([
            'success' => true,
            'message' => 'Yeay! Terima kasih sudah menyelesaikan Kenali Kepribadianku!',
            'data' => [
                'result' => $result->toKidPayload(),
            ],
        ]);
    }

    public function latestResult(ChildProfile $child): JsonResponse
    {
        Gate::authorize('view', $child);

        $latest = PersonalityResult::where('child_profile_id', $child->id)
            ->latest('calculated_at')
            ->first();

        return response()->json([
            'success' => true,
            'data' => $latest?->toKidPayload(),
        ]);
    }

    public function history(ChildProfile $child): JsonResponse
    {
        Gate::authorize('view', $child);

        $results = PersonalityResult::where('child_profile_id', $child->id)
            ->latest('calculated_at')
            ->limit(20)
            ->get()
            ->map(static fn (PersonalityResult $r) => $r->toKidPayload())
            ->values();

        return response()->json([
            'success' => true,
            'data' => $results,
        ]);
    }

    private function formatSessionPayload(PersonalitySession $session): array
    {
        $ids = array_map('intval', $session->question_ids_snapshot ?? []);
        $questionsById = PersonalityQuestion::withTrashed()
            ->whereIn('id', $ids)
            ->with([
                'dimension:id,code,name,kid_label,icon_key,color_hex',
                'options' => static fn ($q) => $q->withTrashed()->orderBy('sort_order'),
            ])
            ->get()
            ->keyBy('id');

        $orderedQuestions = [];
        foreach ($ids as $qid) {
            if (isset($questionsById[$qid])) {
                $orderedQuestions[] = $this->formatKidQuestion($questionsById[$qid]);
            }
        }

        $answers = PersonalityAnswer::where('session_id', $session->id)
            ->get(['question_id', 'option_id'])
            ->map(static fn (PersonalityAnswer $a) => [
                'question_id' => $a->question_id,
                'option_id' => $a->option_id,
            ])
            ->values()
            ->all();

        return [
            'id' => $session->id,
            'child_profile_id' => $session->child_profile_id,
            'grade_level_snapshot' => $session->grade_level_snapshot,
            'grade_band_snapshot' => $session->grade_band_snapshot,
            'status' => $session->status,
            'current_question_index' => $session->current_question_index,
            'total_questions' => count($orderedQuestions),
            'answered_count' => count($answers),
            'started_at' => $session->started_at?->toIso8601String(),
            'last_saved_at' => $session->last_saved_at?->toIso8601String(),
            'answers' => $answers,
            'questions' => $orderedQuestions,
        ];
    }

    /**
     * Format pertanyaan untuk anak: HANYA teks ramah anak & ikon, tanpa tendency_code / social_signal internal.
     */
    private function formatKidQuestion(PersonalityQuestion $q): array
    {
        return [
            'id' => $q->id,
            'dimension_code' => $q->dimension?->code,
            'dimension_kid_label' => $q->dimension?->kid_label ?? 'Kenali Diriku',
            'dimension_color' => $q->dimension?->color_hex ?? '#2563EB',
            'grade_band' => $q->grade_band,
            'context_story' => $q->context_story,
            'prompt_text' => $q->prompt_text,
            'illustration_key' => $q->illustration_key,
            'audio_transcript' => $q->audio_transcript ?: $q->prompt_text,
            'options' => $q->options->map(static fn (PersonalityQuestionOption $o) => [
                'id' => $o->id,
                'option_label' => $o->option_label,
                'option_text' => $o->option_text,
                'illustration_key' => $o->illustration_key,
            ])->values()->all(),
        ];
    }
}
