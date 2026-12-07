<?php

namespace App\Services;

use App\Models\ChildActivityLog;
use App\Models\ChildProfile;
use App\Models\HomeActivityTemplate;
use App\Models\InterestExplorationAnswer;
use App\Models\InterestExplorationDomain;
use App\Models\InterestExplorationDomainScore;
use App\Models\InterestExplorationQuestion;
use App\Models\InterestExplorationSession;
use App\Models\InterestExplorationSnapshot;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class InterestExplorationService
{
    public const DOMAINS_PER_SESSION = 11;
    public const SESSIONS_PER_CYCLE = 4;
    public const ITEMS_PER_DOMAIN_PER_CYCLE = 4;
    public const MAX_SCORE_PER_ITEM = 3;

    /**
     * Prompt Bagian 5 minimum valid (non-NULL) responses before displaying emerging tendency.
     * Note: PDF p.25 recommends >= 3 valid responses for a firmer category summary; both flags
     * (`can_show_tendency` >= 2, `meets_pdf_threshold` >= 3) are exposed transparently.
     */
    public const MIN_VALID_FOR_TENDENCY = 2;
    public const PDF_RECOMMENDED_MIN_VALID = 3;

    public const EXPLORATION_DISCLAIMER = 'Kenali Minatku merupakan kegiatan eksplorasi ketertarikan awal anak saat ini—bukan tes psikologi klinis, bukan diagnosis bakat, bukan ukuran kecerdasan, dan tidak menentukan masa depan secara permanen. Minat anak dapat terus berkembang seiring pengalaman baru.';

    public const NULL_RESPONSE_NOTE = 'Respons "Belum tahu / belum pernah mencoba" disimpan sebagai NULL (tidak dihitung sebagai nilai 0 atau minat rendah) karena anak mungkin belum memiliki kesempatan mencoba aktivitas tersebut.';

    public const LOW_INTEREST_NOTE = 'Respons "Belum tertarik saat ini" (nilai 0) hanya menggambarkan ketertarikan saat ini dan bukan bukti bahwa anak tidak mampu pada bidang tersebut.';

    public function __construct(
        private readonly ParentRecommendationService $recommendationService,
    ) {
    }

    /**
     * Authoritative grade band resolver strictly derived from persisted child profile.
     * Frontend is NEVER allowed to override the child's grade band.
     */
    public function resolveAuthoritativeGradeBand(ChildProfile $child): string
    {
        $grade = (int) $child->grade_level;
        $resolved = ChildProfile::resolveGradeBand($grade);

        if ($child->grade_band !== $resolved) {
            $child->update(['grade_band' => $resolved]);
        }

        return $resolved;
    }

    /**
     * Compute active 4-session cycle progress for ($child, $band).
     */
    public function resolveCycleState(ChildProfile $child, string $band): array
    {
        $domains = InterestExplorationDomain::query()
            ->where('is_active', true)
            ->orderBy('sort_order')
            ->get();

        $activeQuestions = InterestExplorationQuestion::query()
            ->where('grade_band', $band)
            ->where('is_active', true)
            ->orderBy('domain_id')
            ->orderBy('item_number')
            ->orderBy('id')
            ->get();

        $activeByDomain = $activeQuestions->groupBy('domain_id');

        $completedInBand = InterestExplorationSession::query()
            ->where('child_profile_id', $child->id)
            ->where('grade_band_snapshot', $band)
            ->where('status', InterestExplorationSession::STATUS_COMPLETED)
            ->orderBy('cycle_number')
            ->orderBy('session_in_cycle')
            ->orderBy('id')
            ->get();

        $latestCompleted = $completedInBand->last();
        $cycleNumber = $latestCompleted ? (int) $latestCompleted->cycle_number : 1;

        $completedCycleSessions = $completedInBand->where('cycle_number', $cycleNumber);
        $answeredIdsInCycle = $this->getAnsweredQuestionIdsForCycle($child->id, $band, $cycleNumber);

        $remainingByDomain = [];
        $domainsWithRemaining = 0;
        foreach ($domains as $domain) {
            $pool = $activeByDomain->get($domain->id, collect());
            $rem = $pool->reject(fn (InterestExplorationQuestion $q) => isset($answeredIdsInCycle[$q->id]))->values();
            $remainingByDomain[$domain->id] = $rem;
            if ($rem->isNotEmpty()) {
                $domainsWithRemaining++;
            }
        }

        $totalActiveInBand = $activeQuestions->count();
        $answeredActiveInCycle = $activeQuestions->filter(
            fn (InterestExplorationQuestion $q) => isset($answeredIdsInCycle[$q->id])
        )->count();

        $completedFullCycles = $cycleNumber - 1;

        // If every active domain is exhausted in the current cycle, roll over cleanly to cycle + 1!
        if ($domains->isNotEmpty() && $domainsWithRemaining === 0 && $completedCycleSessions->isNotEmpty()) {
            $completedFullCycles = $cycleNumber;
            $cycleNumber++;
            $completedCycleSessions = collect();
            $answeredIdsInCycle = [];
            $answeredActiveInCycle = 0;
            $remainingByDomain = [];
            foreach ($domains as $domain) {
                $remainingByDomain[$domain->id] = $activeByDomain->get($domain->id, collect())->values();
            }
        }

        $sessionsDoneInCycle = $completedCycleSessions->count();
        $targetSessionsInCycle = max(
            1,
            $domains->map(fn (InterestExplorationDomain $d) => $activeByDomain->get($d->id, collect())->count())->max() ?: self::SESSIONS_PER_CYCLE
        );

        return [
            'grade_band' => $band,
            'domains' => $domains,
            'active_by_domain' => $activeByDomain,
            'remaining_by_domain' => $remainingByDomain,
            'cycle_number' => $cycleNumber,
            'completed_full_cycles' => $completedFullCycles,
            'sessions_completed_in_cycle' => $sessionsDoneInCycle,
            'target_sessions_in_cycle' => $targetSessionsInCycle,
            'next_session_in_cycle' => $sessionsDoneInCycle + 1,
            'total_active_in_band' => $totalActiveInBand,
            'answered_unique_in_cycle' => $answeredActiveInCycle,
            'remaining_in_cycle' => max(0, $totalActiveInBand - $answeredActiveInCycle),
            'total_completed_sessions_in_band' => $completedInBand->count(),
            'can_start' => $domains->count() > 0 && $domains->every(
                fn (InterestExplorationDomain $d) => $activeByDomain->get($d->id, collect())->isNotEmpty()
            ),
        ];
    }

    /**
     * Child Mode overview payload (strictly NO numeric response weights exposed).
     */
    public function getChildOverview(ChildProfile $child): array
    {
        $band = $this->resolveAuthoritativeGradeBand($child);
        $cycle = $this->resolveCycleState($child, $band);

        $inProgress = InterestExplorationSession::query()
            ->where('child_profile_id', $child->id)
            ->where('grade_band_snapshot', $band)
            ->where('status', InterestExplorationSession::STATUS_IN_PROGRESS)
            ->latest('started_at')
            ->first();

        $latestSnapshot = InterestExplorationSnapshot::query()
            ->where('child_profile_id', $child->id)
            ->where('grade_band_snapshot', $band)
            ->latest('calculated_at')
            ->latest('id')
            ->first();

        $totalSessionsAllBands = InterestExplorationSession::query()
            ->where('child_profile_id', $child->id)
            ->where('status', InterestExplorationSession::STATUS_COMPLETED)
            ->count();

        $recentSessions = InterestExplorationSession::query()
            ->where('child_profile_id', $child->id)
            ->where('status', InterestExplorationSession::STATUS_COMPLETED)
            ->latest('completed_at')
            ->limit(12)
            ->get()
            ->map(fn (InterestExplorationSession $s) => [
                'id' => $s->id,
                'grade_level' => $s->grade_level_snapshot,
                'grade_band' => $s->grade_band_snapshot,
                'cycle_number' => $s->cycle_number,
                'session_in_cycle' => $s->session_in_cycle,
                'total_questions' => $s->total_questions,
                'answered_count' => $s->answered_count,
                'unknown_count' => $s->null_answered_count,
                'stars_earned' => $s->stars_earned,
                'completed_at' => $s->completed_at?->toIso8601String(),
                'is_previous_band' => $s->grade_band_snapshot !== $band,
            ])
            ->values()
            ->all();

        return [
            'child' => [
                'id' => $child->id,
                'nickname' => $child->nickname,
                'grade_level' => (int) $child->grade_level,
                'grade_band' => $band,
                'audio_enabled' => (bool) $child->audio_enabled,
                'total_stars' => (int) $child->total_stars,
            ],
            'module_title' => 'Kenali Minatku',
            'module_subtitle' => $band === ChildProfile::BAND_1_2
                ? 'Yuk cerita kegiatan apa yang seru untuk kamu coba! Tidak ada jawaban benar atau salah.'
                : 'Eksplorasi 11 bidang kegiatan seru sesuai kelasmu. Satu sesi hanya 11 pertanyaan ringan—tidak ada jawaban benar atau salah!',
            'cycle' => [
                'grade_band' => $band,
                'cycle_number' => $cycle['cycle_number'],
                'completed_full_cycles' => $cycle['completed_full_cycles'],
                'sessions_completed_in_cycle' => $cycle['sessions_completed_in_cycle'],
                'target_sessions_in_cycle' => $cycle['target_sessions_in_cycle'],
                'next_session_in_cycle' => $cycle['next_session_in_cycle'],
                'questions_per_session' => $cycle['domains']->count(),
                'total_active_in_band' => $cycle['total_active_in_band'],
                'answered_unique_in_cycle' => $cycle['answered_unique_in_cycle'],
                'remaining_in_cycle' => $cycle['remaining_in_cycle'],
                'total_completed_sessions_in_band' => $cycle['total_completed_sessions_in_band'],
                'total_completed_sessions_all_bands' => $totalSessionsAllBands,
                'can_start' => $cycle['can_start'],
                'cycle_progress_percentage' => $cycle['total_active_in_band'] > 0
                    ? round(($cycle['answered_unique_in_cycle'] / $cycle['total_active_in_band']) * 100, 1)
                    : 0.0,
            ],
            'domains_count' => $cycle['domains']->count(),
            'domains_preview' => $cycle['domains']->map(fn (InterestExplorationDomain $d) => [
                'code' => $d->code,
                'short_name' => $d->short_name,
                'kid_label' => $d->kid_label,
                'domain_group' => $d->domain_group,
                'icon_key' => $d->icon_key,
                'color_hex' => $d->color_hex,
            ])->values()->all(),
            'in_progress_session' => $inProgress ? [
                'id' => $inProgress->id,
                'grade_band' => $inProgress->grade_band_snapshot,
                'cycle_number' => $inProgress->cycle_number,
                'session_in_cycle' => $inProgress->session_in_cycle,
                'total_questions' => $inProgress->total_questions,
                'answered_count' => $inProgress->answered_count,
                'current_question_index' => $inProgress->current_question_index,
                'started_at' => $inProgress->started_at?->toIso8601String(),
                'last_saved_at' => $inProgress->last_saved_at?->toIso8601String(),
            ] : null,
            'latest_kid_result' => $latestSnapshot ? $this->formatKidSnapshotResult($child, $latestSnapshot) : null,
            'recent_sessions' => $recentSessions,
            'notice' => self::EXPLORATION_DISCLAIMER,
        ];
    }

    /**
     * Start a new 11-question session (1 per domain, random without repetition in 44-question cycle)
     * or resume an existing in_progress session for the child's current grade band.
     *
     * @return array{session: InterestExplorationSession, resumed: bool}
     */
    public function startSession(ChildProfile $child, array $options = []): array
    {
        $band = $this->resolveAuthoritativeGradeBand($child);
        $forceNew = (bool) ($options['force_new'] ?? false);
        $rawKey = $options['idempotency_key'] ?? null;
        $idempotencyKey = is_string($rawKey) && trim($rawKey) !== ''
            ? substr(trim($rawKey), 0, 100)
            : null;

        return DB::transaction(function () use ($child, $band, $forceNew, $idempotencyKey): array {
            if ($idempotencyKey !== null) {
                $existingByKey = InterestExplorationSession::query()
                    ->where('child_profile_id', $child->id)
                    ->where('idempotency_key', $idempotencyKey)
                    ->first();
                if ($existingByKey !== null) {
                    return ['session' => $existingByKey, 'resumed' => true];
                }
            }

            $existing = InterestExplorationSession::query()
                ->where('child_profile_id', $child->id)
                ->where('grade_band_snapshot', $band)
                ->where('status', InterestExplorationSession::STATUS_IN_PROGRESS)
                ->lockForUpdate()
                ->latest('started_at')
                ->first();

            if ($existing !== null) {
                if ($forceNew) {
                    $existing->update(['status' => InterestExplorationSession::STATUS_ABANDONED]);
                } else {
                    return ['session' => $existing, 'resumed' => true];
                }
            }

            $cycle = $this->resolveCycleState($child, $band);
            /** @var Collection<int, InterestExplorationDomain> $domains */
            $domains = $cycle['domains'];

            if ($domains->isEmpty()) {
                throw ValidationException::withMessages([
                    'domains' => ['Belum ada bidang eksplorasi Kenali Minatku yang aktif.'],
                ]);
            }

            $selectedQuestions = [];
            $selectedIds = [];
            $missingDomains = [];

            foreach ($domains as $domain) {
                /** @var Collection<int, InterestExplorationQuestion> $remPool */
                $remPool = $cycle['remaining_by_domain'][$domain->id] ?? collect();
                /** @var Collection<int, InterestExplorationQuestion> $allPool */
                $allPool = $cycle['active_by_domain']->get($domain->id, collect());

                if ($allPool->isEmpty()) {
                    $missingDomains[] = $domain->name;
                    continue;
                }

                $candidatePool = $remPool->isNotEmpty()
                    ? $remPool
                    : $allPool->reject(fn (InterestExplorationQuestion $q) => isset($selectedIds[$q->id]))->values();

                if ($candidatePool->isEmpty()) {
                    $missingDomains[] = $domain->name;
                    continue;
                }

                $pickIdx = random_int(0, $candidatePool->count() - 1);
                /** @var InterestExplorationQuestion $chosen */
                $chosen = $candidatePool->get($pickIdx);
                $selectedIds[$chosen->id] = true;
                $selectedQuestions[] = [
                    'question' => $chosen,
                    'domain' => $domain,
                ];
            }

            if (count($missingDomains) > 0) {
                throw ValidationException::withMessages([
                    'questions' => [
                        'Bank pertanyaan aktif belum lengkap untuk kelompok kelas ' . $band . ' pada bidang: ' . implode(', ', $missingDomains) . '.',
                    ],
                ]);
            }

            // Shuffle question presentation order randomly (1 question per each of the 11 domains)
            $selectedQuestions = $this->secureShuffle($selectedQuestions);

            $snapshot = [];
            foreach ($selectedQuestions as $idx => $entry) {
                /** @var InterestExplorationQuestion $q */
                $q = $entry['question'];
                /** @var InterestExplorationDomain $d */
                $d = $entry['domain'];

                $snapshot[] = [
                    'order' => $idx + 1,
                    'question_id' => $q->id,
                    'code' => $q->code,
                    'domain_id' => $d->id,
                    'domain_code' => $d->code,
                    'domain_name' => $d->name,
                    'domain_short_name' => $d->short_name,
                    'domain_kid_label' => $d->kid_label,
                    'domain_group' => $d->domain_group,
                    'domain_icon_key' => $d->icon_key,
                    'domain_color_hex' => $d->color_hex,
                    'item_number' => (int) $q->item_number,
                    'grade_band' => $q->grade_band,
                    'question_text' => $q->question_text,
                ];
            }

            $now = now();
            $session = InterestExplorationSession::create([
                'child_profile_id' => $child->id,
                'grade_level_snapshot' => (int) $child->grade_level,
                'grade_band_snapshot' => $band,
                'cycle_number' => $cycle['cycle_number'],
                'session_in_cycle' => $cycle['next_session_in_cycle'],
                'status' => InterestExplorationSession::STATUS_IN_PROGRESS,
                'questions_snapshot' => $snapshot,
                'total_questions' => count($snapshot),
                'answered_count' => 0,
                'valid_answered_count' => 0,
                'null_answered_count' => 0,
                'current_question_index' => 0,
                'idempotency_key' => $idempotencyKey,
                'stars_earned' => 0,
                'started_at' => $now,
                'last_saved_at' => $now,
            ]);

            return ['session' => $session, 'resumed' => false];
        });
    }

    /**
     * Save or update responses idempotently; server assigns authoritative score (3, 2, NULL, 0).
     * Any client-sent score/weight is strictly ignored.
     *
     * @param  array<int, array{question_id: int, response_code: string}>  $answers
     */
    public function saveAnswers(
        ChildProfile $child,
        InterestExplorationSession $session,
        array $answers,
        ?int $currentQuestionIndex = null
    ): InterestExplorationSession {
        $this->assertSessionOwnership($child, $session);

        if ($session->status === InterestExplorationSession::STATUS_COMPLETED) {
            throw new ConflictHttpException('Sesi eksplorasi ini sudah selesai dan tidak dapat diubah lagi.');
        }

        if ($session->status !== InterestExplorationSession::STATUS_IN_PROGRESS) {
            throw ValidationException::withMessages([
                'session' => ['Sesi eksplorasi ini sudah tidak aktif. Silakan mulai sesi baru.'],
            ]);
        }

        $snapshotById = [];
        foreach (($session->questions_snapshot ?? []) as $item) {
            $snapshotById[(int) $item['question_id']] = $item;
        }

        $allowedCodes = InterestExplorationQuestion::allowedResponseCodes();
        $normalized = [];
        foreach ($answers as $idx => $entry) {
            $qid = (int) ($entry['question_id'] ?? 0);
            $code = trim((string) ($entry['response_code'] ?? ''));

            if (! isset($snapshotById[$qid])) {
                throw ValidationException::withMessages([
                    "answers.{$idx}.question_id" => ["Pertanyaan #{$qid} bukan bagian dari sesi ini."],
                ]);
            }
            if (! in_array($code, $allowedCodes, true)) {
                throw ValidationException::withMessages([
                    "answers.{$idx}.response_code" => ["Kode respons tidak valid: '{$code}'."],
                ]);
            }

            // De-duplicate repeated question_id in the same payload (latest wins)
            $normalized[$qid] = $code;
        }

        return DB::transaction(function () use ($child, $session, $snapshotById, $normalized, $currentQuestionIndex): InterestExplorationSession {
            /** @var InterestExplorationSession $locked */
            $locked = InterestExplorationSession::query()
                ->where('id', $session->id)
                ->lockForUpdate()
                ->firstOrFail();

            if ($locked->status === InterestExplorationSession::STATUS_COMPLETED) {
                throw new ConflictHttpException('Sesi eksplorasi ini sudah selesai dan tidak dapat diubah lagi.');
            }
            if ($locked->status !== InterestExplorationSession::STATUS_IN_PROGRESS) {
                throw ValidationException::withMessages([
                    'session' => ['Sesi eksplorasi ini tidak aktif lagi.'],
                ]);
            }

            $now = now();
            foreach ($normalized as $qid => $responseCode) {
                $item = $snapshotById[$qid];
                // Server-authoritative score: 3, 2, NULL (never 0!), or 0
                $score = InterestExplorationQuestion::resolveScore($responseCode);
                $label = InterestExplorationQuestion::resolveLabel($responseCode);
                $qExists = InterestExplorationQuestion::withTrashed()->where('id', $qid)->exists();

                InterestExplorationAnswer::updateOrCreate(
                    [
                        'session_id' => $locked->id,
                        'question_order' => (int) $item['order'],
                    ],
                    [
                        'child_profile_id' => $child->id,
                        'question_id' => $qExists ? $qid : null,
                        'domain_id' => (int) $item['domain_id'],
                        'domain_code' => (string) $item['domain_code'],
                        'question_code_snapshot' => (string) $item['code'],
                        'question_text_snapshot' => (string) $item['question_text'],
                        'response_code' => $responseCode,
                        'response_label_snapshot' => $label,
                        'response_score' => $score,
                        'answered_at' => $now,
                    ]
                );
            }

            $savedRows = InterestExplorationAnswer::query()
                ->where('session_id', $locked->id)
                ->get(['id', 'response_score']);

            $answeredCount = $savedRows->count();
            $nullCount = $savedRows->filter(fn (InterestExplorationAnswer $a) => $a->getRawOriginal('response_score') === null)->count();
            $validCount = $answeredCount - $nullCount;

            $update = [
                'answered_count' => $answeredCount,
                'valid_answered_count' => $validCount,
                'null_answered_count' => $nullCount,
                'last_saved_at' => $now,
            ];

            if ($currentQuestionIndex !== null) {
                $maxIdx = max(0, $locked->total_questions - 1);
                $update['current_question_index'] = max(0, min($currentQuestionIndex, $maxIdx));
            }

            $locked->update($update);

            return $locked->fresh(['answers']);
        });
    }

    /**
     * Atomically finalize a session, compute NULL-safe per-domain scores WITHOUT double-counting,
     * persist historical snapshot + latest domain scores, log activity, and refresh recommendations.
     */
    public function submitSession(ChildProfile $child, InterestExplorationSession $session): InterestExplorationSnapshot
    {
        $this->assertSessionOwnership($child, $session);

        $snapshot = DB::transaction(function () use ($child, $session): InterestExplorationSnapshot {
            /** @var InterestExplorationSession $locked */
            $locked = InterestExplorationSession::query()
                ->where('id', $session->id)
                ->lockForUpdate()
                ->firstOrFail();

            if ($locked->status === InterestExplorationSession::STATUS_COMPLETED) {
                throw new ConflictHttpException('Sesi eksplorasi ini sudah diselesaikan sebelumnya.');
            }
            if ($locked->status !== InterestExplorationSession::STATUS_IN_PROGRESS) {
                throw ValidationException::withMessages([
                    'session' => ['Sesi eksplorasi ini sudah dibatalkan dan tidak dapat diselesaikan.'],
                ]);
            }

            $items = $locked->questions_snapshot ?? [];
            if (count($items) === 0) {
                throw ValidationException::withMessages([
                    'session' => ['Daftar pertanyaan pada sesi ini kosong.'],
                ]);
            }

            $answersByOrder = InterestExplorationAnswer::query()
                ->where('session_id', $locked->id)
                ->get()
                ->keyBy('question_order');

            $unansweredOrders = [];
            foreach ($items as $item) {
                $ord = (int) $item['order'];
                if (! $answersByOrder->has($ord)) {
                    $unansweredOrders[] = $ord;
                }
            }

            if (count($unansweredOrders) > 0) {
                $preview = implode(', ', array_slice($unansweredOrders, 0, 5));
                throw ValidationException::withMessages([
                    'answers' => [
                        'Masih ada ' . count($unansweredOrders) . " pertanyaan yang belum dijawab (nomor: {$preview}).",
                    ],
                    'unanswered_orders' => $unansweredOrders,
                ]);
            }

            $now = now();
            $sessionNullCount = 0;
            $sessionValidCount = 0;
            $sessionDomainBreakdown = [];

            foreach ($items as $item) {
                $ord = (int) $item['order'];
                /** @var InterestExplorationAnswer $ans */
                $ans = $answersByOrder->get($ord);
                // Re-assert authoritative score strictly from response_code
                $authScore = InterestExplorationQuestion::resolveScore($ans->response_code);
                if ($ans->getRawOriginal('response_score') !== $authScore) {
                    $ans->update(['response_score' => $authScore]);
                }

                if ($authScore === null) {
                    $sessionNullCount++;
                } else {
                    $sessionValidCount++;
                }

                $sessionDomainBreakdown[] = [
                    'order' => $ord,
                    'question_id' => $ans->question_id,
                    'question_code' => $ans->question_code_snapshot,
                    'domain_code' => $ans->domain_code,
                    'domain_name' => (string) ($item['domain_name'] ?? $ans->domain_code),
                    'domain_kid_label' => (string) ($item['domain_kid_label'] ?? $ans->domain_code),
                    'domain_group' => (string) ($item['domain_group'] ?? InterestExplorationDomain::GROUP_RIASEC),
                    'response_code' => $ans->response_code,
                    'response_label' => $ans->response_label_snapshot,
                    'is_scored' => $authScore !== null,
                    'score_value' => $authScore, // Used only in parent/admin/server records, stripped from kid payload
                ];
            }

            $starsEarned = 3; // Neutral effort celebration — NEVER based on which interest child picks!
            $locked->update([
                'status' => InterestExplorationSession::STATUS_COMPLETED,
                'answered_count' => count($items),
                'valid_answered_count' => $sessionValidCount,
                'null_answered_count' => $sessionNullCount,
                'stars_earned' => $starsEarned,
                'last_saved_at' => $now,
                'completed_at' => $now,
            ]);

            $child->increment('total_stars', $starsEarned);

            // Recompute cumulative NULL-safe per-domain scores for this child's grade_band
            $band = $locked->grade_band_snapshot;
            $domains = InterestExplorationDomain::query()
                ->where('is_active', true)
                ->orderBy('sort_order')
                ->get();

            $activeCountsByDomain = InterestExplorationQuestion::query()
                ->where('grade_band', $band)
                ->where('is_active', true)
                ->selectRaw('domain_id, COUNT(*) as c')
                ->groupBy('domain_id')
                ->pluck('c', 'domain_id')
                ->all();

            $completedSessionIdsInBand = InterestExplorationSession::query()
                ->where('child_profile_id', $child->id)
                ->where('grade_band_snapshot', $band)
                ->where('status', InterestExplorationSession::STATUS_COMPLETED)
                ->pluck('id')
                ->all();

            $allAnswersInBand = InterestExplorationAnswer::query()
                ->whereIn('session_id', $completedSessionIdsInBand)
                ->where('child_profile_id', $child->id)
                ->get();

            $answersGroupedByDomain = $allAnswersInBand->groupBy('domain_id');

            $cumulativeScores = [];
            $emergingDomains = [];
            $needsExplorationDomains = [];
            $totalAnsweredCum = 0;
            $totalValidCum = 0;
            $totalNullCum = 0;

            foreach ($domains as $domain) {
                /** @var Collection<int, InterestExplorationAnswer> $domAnswers */
                $domAnswers = $answersGroupedByDomain->get($domain->id, collect());
                $totalAns = $domAnswers->count();
                $validSum = 0;
                $validCnt = 0;
                $nullCnt = 0;

                foreach ($domAnswers as $da) {
                    $raw = $da->getRawOriginal('response_score');
                    if ($raw === null) {
                        $nullCnt++;
                    } else {
                        $validCnt++;
                        $validSum += (int) $raw;
                    }
                }

                $totalAnsweredCum += $totalAns;
                $totalValidCum += $validCnt;
                $totalNullCum += $nullCnt;

                // STRICT formula: (sum_valid / (count_valid * 3)) * 100; NULL excluded from numerator AND denominator!
                $maxPossible = $validCnt * self::MAX_SCORE_PER_ITEM;
                $interestScore = $validCnt > 0
                    ? round(($validSum / $maxPossible) * 100, 2)
                    : null;

                $cycleDenominator = max(self::ITEMS_PER_DOMAIN_PER_CYCLE, (int) ($activeCountsByDomain[$domain->id] ?? self::ITEMS_PER_DOMAIN_PER_CYCLE));
                $completenessPct = round(min(100.0, ($totalAns / $cycleDenominator) * 100), 2);

                $interp = $this->interpretDomain($domain, $validCnt, $nullCnt, $interestScore);

                $row = [
                    'domain_id' => $domain->id,
                    'code' => $domain->code,
                    'name' => $domain->name,
                    'short_name' => $domain->short_name,
                    'kid_label' => $domain->kid_label,
                    'domain_group' => $domain->domain_group,
                    'domain_group_label' => $domain->isRiasec()
                        ? 'Kerangka Dasar RIASEC'
                        : 'Konteks Eksplorasi Tambahan',
                    'related_riasec_codes' => $domain->related_riasec_codes ?? [],
                    'icon_key' => $domain->icon_key,
                    'color_hex' => $domain->color_hex,
                    'sort_order' => $domain->sort_order,
                    'interest_score' => $interestScore,
                    'raw_score_sum' => $validSum,
                    'max_possible_score' => $maxPossible,
                    'valid_answers_count' => $validCnt,
                    'null_answers_count' => $nullCnt,
                    'total_answers_count' => $totalAns,
                    'completeness_percentage' => $completenessPct,
                    'is_preliminary' => $validCnt < self::MIN_VALID_FOR_TENDENCY,
                    'can_show_tendency' => $interp['can_show_tendency'],
                    'meets_pdf_threshold' => $interp['meets_pdf_threshold'],
                    'sufficiency_level' => $interp['sufficiency_level'],
                    'interpretation_code' => $interp['interpretation_code'],
                    'interpretation_label' => $interp['interpretation_label'],
                    'interpretation_description' => $interp['interpretation_description'],
                ];

                $cumulativeScores[] = $row;

                if ($row['can_show_tendency'] && $interestScore !== null && $interestScore >= 50.0) {
                    $emergingDomains[] = $row;
                } elseif (! $row['can_show_tendency'] || $nullCnt >= 2) {
                    $needsExplorationDomains[] = $row;
                }
            }

            usort($emergingDomains, fn ($a, $b) => [$b['interest_score'] ?? -1, $b['valid_answers_count']] <=> [$a['interest_score'] ?? -1, $a['valid_answers_count']]);

            $cycleTargetTotal = max(1, array_sum($activeCountsByDomain) ?: (self::DOMAINS_PER_SESSION * self::SESSIONS_PER_CYCLE));
            $overallCompleteness = round(min(100.0, ($totalAnsweredCum / $cycleTargetTotal) * 100), 2);

            $kidSummary = $this->buildKidSummary($child->nickname, $band, $sessionDomainBreakdown, $emergingDomains, $locked->session_in_cycle);
            $parentSummary = $this->buildParentSummary(
                $child->nickname,
                $band,
                count($completedSessionIdsInBand),
                $totalValidCum,
                $totalNullCum,
                $emergingDomains,
                $needsExplorationDomains
            );

            $snap = InterestExplorationSnapshot::create([
                'child_profile_id' => $child->id,
                'session_id' => $locked->id,
                'grade_level_snapshot' => $locked->grade_level_snapshot,
                'grade_band_snapshot' => $band,
                'cycle_number' => $locked->cycle_number,
                'session_in_cycle' => $locked->session_in_cycle,
                'sessions_completed_total' => count($completedSessionIdsInBand),
                'questions_answered_cumulative' => $totalAnsweredCum,
                'valid_answers_cumulative' => $totalValidCum,
                'null_answers_cumulative' => $totalNullCum,
                'completeness_percentage' => $overallCompleteness,
                'session_domain_breakdown' => $sessionDomainBreakdown,
                'cumulative_domain_scores' => $cumulativeScores,
                'emerging_domains' => $emergingDomains,
                'needs_exploration_domains' => $needsExplorationDomains,
                'kid_summary' => $kidSummary,
                'parent_summary' => $parentSummary,
                'calculated_at' => $now,
            ]);

            foreach ($cumulativeScores as $row) {
                InterestExplorationDomainScore::updateOrCreate(
                    [
                        'child_profile_id' => $child->id,
                        'grade_band' => $band,
                        'domain_id' => $row['domain_id'],
                    ],
                    [
                        'domain_code' => $row['code'],
                        'snapshot_id' => $snap->id,
                        'interest_score' => $row['interest_score'], // Stays NULL when valid_answers_count === 0!
                        'raw_score_sum' => $row['raw_score_sum'],
                        'valid_answers_count' => $row['valid_answers_count'],
                        'null_answers_count' => $row['null_answers_count'],
                        'total_answers_count' => $row['total_answers_count'],
                        'completeness_percentage' => $row['completeness_percentage'],
                        'sufficiency_level' => $row['sufficiency_level'],
                        'interpretation_code' => $row['interpretation_code'],
                        'interpretation_label' => $row['interpretation_label'],
                        'interpretation_description' => $row['interpretation_description'],
                        'can_show_tendency' => $row['can_show_tendency'],
                        'calculated_at' => $now,
                    ]
                );
            }

            ChildActivityLog::create([
                'child_profile_id' => $child->id,
                'event_type' => 'interest_exploration_132_completed',
                'title' => "Menyelesaikan Kenali Minatku (Sesi {$locked->session_in_cycle} • Siklus {$locked->cycle_number})",
                'subtitle' => "Kelompok Kelas {$band} SD • {$sessionValidCount} respons bernilai, {$sessionNullCount} belum pernah dicoba",
                'metadata' => [
                    'session_id' => $locked->id,
                    'snapshot_id' => $snap->id,
                    'grade_band' => $band,
                    'cycle_number' => $locked->cycle_number,
                    'session_in_cycle' => $locked->session_in_cycle,
                    'valid_count' => $sessionValidCount,
                    'null_count' => $sessionNullCount,
                    'stars_earned' => $starsEarned,
                ],
                'occurred_at' => $now,
            ]);

            return $snap;
        });

        // Integrate directly with existing ParentRecommendationService (no duplicate system!)
        try {
            $this->recommendationService->generateForChild($child->fresh());
        } catch (\Throwable) {
            // Never fail session completion if optional recommendation sync cannot run
        }

        return $snapshot;
    }

    /**
     * Format sanitized Child Mode in-progress session payload (ZERO numeric score weights!).
     */
    public function formatKidSessionPayload(InterestExplorationSession $session): array
    {
        $session->loadMissing('answers');

        $questions = [];
        foreach (($session->questions_snapshot ?? []) as $item) {
            $questions[] = [
                'order' => (int) $item['order'],
                'question_id' => (int) $item['question_id'],
                'code' => (string) $item['code'],
                'domain_code' => (string) $item['domain_code'],
                'domain_short_name' => (string) ($item['domain_short_name'] ?? $item['domain_name'] ?? ''),
                'domain_kid_label' => (string) ($item['domain_kid_label'] ?? ''),
                'domain_group' => (string) ($item['domain_group'] ?? InterestExplorationDomain::GROUP_RIASEC),
                'domain_icon_key' => (string) ($item['domain_icon_key'] ?? 'explore'),
                'domain_color_hex' => (string) ($item['domain_color_hex'] ?? '#2563EB'),
                'grade_band' => (string) ($item['grade_band'] ?? $session->grade_band_snapshot),
                'question_text' => (string) $item['question_text'],
            ];
        }

        // Only expose selected response_code & label — NO response_score!
        $answers = $session->answers->map(fn (InterestExplorationAnswer $a) => [
            'question_id' => $a->question_id,
            'question_order' => (int) $a->question_order,
            'response_code' => $a->response_code,
            'response_label' => $a->response_label_snapshot,
        ])->values()->all();

        return [
            'id' => $session->id,
            'child_profile_id' => $session->child_profile_id,
            'grade_level' => $session->grade_level_snapshot,
            'grade_band' => $session->grade_band_snapshot,
            'cycle_number' => $session->cycle_number,
            'session_in_cycle' => $session->session_in_cycle,
            'status' => $session->status,
            'total_questions' => $session->total_questions,
            'answered_count' => count($answers),
            'current_question_index' => $session->current_question_index,
            'started_at' => $session->started_at?->toIso8601String(),
            'last_saved_at' => $session->last_saved_at?->toIso8601String(),
            'response_options' => InterestExplorationQuestion::kidResponseOptions(),
            'questions' => $questions,
            'answers' => $answers,
        ];
    }

    /**
     * Warm, kid-friendly post-session summary (NO numeric test score, NO ranking, NO career lock-in!).
     */
    public function formatKidSnapshotResult(ChildProfile $child, InterestExplorationSnapshot $snapshot): array
    {
        $sessionItems = $snapshot->session_domain_breakdown ?? [];
        $sessionExcited = [];
        $sessionCurious = [];
        $sessionNewToTry = [];

        foreach ($sessionItems as $it) {
            $code = (string) ($it['response_code'] ?? '');
            $label = (string) ($it['domain_kid_label'] ?? $it['domain_name'] ?? '');
            if ($code === InterestExplorationQuestion::RESPONSE_VERY_INTERESTED) {
                $sessionExcited[] = [
                    'domain_code' => $it['domain_code'],
                    'kid_label' => $label,
                    'domain_name' => $it['domain_name'],
                ];
            } elseif ($code === InterestExplorationQuestion::RESPONSE_INTERESTED) {
                $sessionCurious[] = [
                    'domain_code' => $it['domain_code'],
                    'kid_label' => $label,
                    'domain_name' => $it['domain_name'],
                ];
            } elseif ($code === InterestExplorationQuestion::RESPONSE_UNKNOWN) {
                $sessionNewToTry[] = [
                    'domain_code' => $it['domain_code'],
                    'kid_label' => $label,
                    'domain_name' => $it['domain_name'],
                ];
            }
        }

        $emergingKid = array_map(fn (array $d) => [
            'code' => $d['code'],
            'kid_label' => $d['kid_label'],
            'short_name' => $d['short_name'],
            'color_hex' => $d['color_hex'],
            'icon_key' => $d['icon_key'],
            'interpretation_label' => $d['interpretation_label'],
        ], array_slice($snapshot->emerging_domains ?? [], 0, 4));

        $funIdeas = $this->buildBalancedActivityIdeas(
            $snapshot->grade_band_snapshot,
            $snapshot->cumulative_domain_scores ?? [],
            limit: 4
        );

        return [
            'snapshot_id' => $snapshot->id,
            'session_id' => $snapshot->session_id,
            'child_nickname' => $child->nickname,
            'grade_band' => $snapshot->grade_band_snapshot,
            'cycle_number' => $snapshot->cycle_number,
            'session_in_cycle' => $snapshot->session_in_cycle,
            'sessions_completed_total' => $snapshot->sessions_completed_total,
            'completeness_percentage' => (float) $snapshot->completeness_percentage,
            'stars_earned' => 3,
            'headline' => 'Hebat! Kamu sudah menyelesaikan sesi eksplorasi minat!',
            'message' => $snapshot->kid_summary,
            'encouragement' => 'Ayo coba kegiatan lain untuk menemukan hal-hal baru yang kamu sukai!',
            'session_highlights' => [
                'very_interested' => $sessionExcited,
                'interested' => $sessionCurious,
                'new_to_explore' => $sessionNewToTry,
            ],
            'emerging_activities' => $emergingKid,
            'has_enough_for_emerging' => count($emergingKid) > 0,
            'fun_activity_ideas' => $funIdeas,
            'calculated_at' => $snapshot->calculated_at?->toIso8601String(),
            'disclaimer' => 'Ini bukan ujian dan tidak ada jawaban benar atau salah. Minatmu boleh terus berubah saat mencoba hal baru!',
        ];
    }

    /**
     * Complete Parent Dashboard summary covering ALL 10 items required by Bagian 6
     * + integrated HomeActivityTemplate recommendations (Bagian 7).
     */
    public function getParentSummary(ChildProfile $child, ?string $requestedBand = null): array
    {
        $currentBand = $this->resolveAuthoritativeGradeBand($child);

        $availableBandsWithHistory = InterestExplorationSession::query()
            ->where('child_profile_id', $child->id)
            ->where('status', InterestExplorationSession::STATUS_COMPLETED)
            ->distinct()
            ->pluck('grade_band_snapshot')
            ->values()
            ->all();

        $activeViewBand = ($requestedBand !== null && in_array($requestedBand, InterestExplorationQuestion::ALLOWED_BANDS, true))
            ? $requestedBand
            : $currentBand;

        $domains = InterestExplorationDomain::query()
            ->where('is_active', true)
            ->orderBy('sort_order')
            ->get();

        $snapshotsInBand = InterestExplorationSnapshot::query()
            ->where('child_profile_id', $child->id)
            ->where('grade_band_snapshot', $activeViewBand)
            ->orderBy('calculated_at', 'asc')
            ->orderBy('id', 'asc')
            ->get();

        $latestSnapshot = $snapshotsInBand->last();
        $cycleState = $this->resolveCycleState($child, $activeViewBand);

        $allSessionsDesc = InterestExplorationSession::query()
            ->where('child_profile_id', $child->id)
            ->where('status', InterestExplorationSession::STATUS_COMPLETED)
            ->with('snapshot:id,session_id,completeness_percentage,parent_summary,calculated_at')
            ->latest('completed_at')
            ->latest('id')
            ->limit(25)
            ->get()
            ->map(fn (InterestExplorationSession $s) => [
                'id' => $s->id,
                'grade_level' => $s->grade_level_snapshot,
                'grade_band' => $s->grade_band_snapshot,
                'is_current_band' => $s->grade_band_snapshot === $currentBand,
                'cycle_number' => $s->cycle_number,
                'session_in_cycle' => $s->session_in_cycle,
                'total_questions' => $s->total_questions,
                'answered_count' => $s->answered_count,
                'valid_answered_count' => $s->valid_answered_count,
                'null_answered_count' => $s->null_answered_count,
                'completeness_after' => $s->snapshot ? (float) $s->snapshot->completeness_percentage : null,
                'completed_at' => $s->completed_at?->toIso8601String(),
            ])
            ->values()
            ->all();

        $inProgress = InterestExplorationSession::query()
            ->where('child_profile_id', $child->id)
            ->where('grade_band_snapshot', $currentBand)
            ->where('status', InterestExplorationSession::STATUS_IN_PROGRESS)
            ->latest('started_at')
            ->first();

        $lastExploredAt = InterestExplorationSession::query()
            ->where('child_profile_id', $child->id)
            ->where('status', InterestExplorationSession::STATUS_COMPLETED)
            ->max('completed_at');

        // Read latest normalized rows from interest_exploration_domain_scores
        $storedDomainScores = InterestExplorationDomainScore::query()
            ->where('child_profile_id', $child->id)
            ->where('grade_band', $activeViewBand)
            ->get()
            ->keyBy('domain_id');

        $domainCards = [];
        foreach ($domains as $d) {
            /** @var ?InterestExplorationDomainScore $st */
            $st = $storedDomainScores->get($d->id);
            $validCnt = $st ? $st->valid_answers_count : 0;
            $nullCnt = $st ? $st->null_answers_count : 0;
            $totalCnt = $st ? $st->total_answers_count : 0;
            $score = $st ? $st->nullable_score : null;

            $domainCards[] = [
                'domain_id' => $d->id,
                'code' => $d->code,
                'name' => $d->name,
                'short_name' => $d->short_name,
                'kid_label' => $d->kid_label,
                'domain_group' => $d->domain_group,
                'domain_group_label' => $d->isRiasec()
                    ? 'Kerangka Dasar RIASEC'
                    : 'Konteks Eksplorasi Tambahan (Bukan RIASEC Baru)',
                'related_riasec_codes' => $d->related_riasec_codes ?? [],
                'description' => $d->description,
                'parent_guidance' => $d->parent_guidance,
                'icon_key' => $d->icon_key,
                'color_hex' => $d->color_hex,
                'sort_order' => $d->sort_order,
                'interest_score' => $score,
                'raw_score_sum' => $st ? $st->raw_score_sum : 0,
                'max_possible_score' => $validCnt * self::MAX_SCORE_PER_ITEM,
                'valid_answers_count' => $validCnt,
                'null_answers_count' => $nullCnt,
                'total_answers_count' => $totalCnt,
                'completeness_percentage' => $st ? (float) $st->completeness_percentage : 0.0,
                'is_preliminary' => $validCnt < self::MIN_VALID_FOR_TENDENCY,
                'can_show_tendency' => $st ? (bool) $st->can_show_tendency : false,
                'meets_pdf_threshold' => $validCnt >= self::PDF_RECOMMENDED_MIN_VALID,
                'sufficiency_level' => $st ? $st->sufficiency_level : 'insufficient_data',
                'interpretation_code' => $st ? $st->interpretation_code : 'insufficient_data',
                'interpretation_label' => $st ? $st->interpretation_label : 'Data belum cukup',
                'interpretation_description' => $st
                    ? $st->interpretation_description
                    : 'Belum ada jawaban pada bidang ini. Lanjutkan sesi eksplorasi secara bertahap.',
            ];
        }

        $emergingDomains = array_values(array_filter(
            $domainCards,
            fn (array $c) => $c['can_show_tendency'] && $c['interest_score'] !== null && $c['interest_score'] >= 50.0
        ));
        usort($emergingDomains, fn ($a, $b) => [$b['interest_score'] ?? -1, $b['valid_answers_count']] <=> [$a['interest_score'] ?? -1, $a['valid_answers_count']]);

        $needsExplorationDomains = array_values(array_filter(
            $domainCards,
            fn (array $c) => ! $c['can_show_tendency'] || $c['null_answers_count'] >= 2
        ));

        // Trend over time across snapshots in $activeViewBand
        $trendOverTime = $this->buildDomainTrendSeries($snapshotsInBand);

        // Diverse age-adapted activity ideas (integrated with existing HomeActivityTemplate bank!)
        $activityIdeas = $this->buildBalancedActivityIdeas($activeViewBand, $domainCards, limit: 6);

        return [
            'child' => [
                'id' => $child->id,
                'nickname' => $child->nickname,
                'full_name' => $child->full_name,
                'grade_level' => (int) $child->grade_level,
                'current_grade_band' => $currentBand,
            ],
            'viewing_grade_band' => $activeViewBand,
            'is_viewing_archived_band' => $activeViewBand !== $currentBand,
            'available_history_bands' => array_values(array_unique(array_merge([$currentBand], $availableBandsWithHistory))),
            'has_data' => $latestSnapshot !== null,
            'has_in_progress_session' => $inProgress !== null,
            'in_progress_session' => $inProgress ? [
                'id' => $inProgress->id,
                'cycle_number' => $inProgress->cycle_number,
                'session_in_cycle' => $inProgress->session_in_cycle,
                'answered_count' => $inProgress->answered_count,
                'total_questions' => $inProgress->total_questions,
                'last_saved_at' => $inProgress->last_saved_at?->toIso8601String(),
            ] : null,
            'last_explored_at' => $lastExploredAt ? \Illuminate\Support\Carbon::parse($lastExploredAt)->toIso8601String() : null,
            'overview_metrics' => [
                'sessions_completed_in_band' => $snapshotsInBand->count(),
                'current_cycle_number' => $cycleState['cycle_number'],
                'completed_full_cycles' => $cycleState['completed_full_cycles'],
                'sessions_in_current_cycle' => $cycleState['sessions_completed_in_cycle'],
                'target_sessions_per_cycle' => $cycleState['target_sessions_in_cycle'],
                'total_questions_in_band' => $cycleState['total_active_in_band'],
                'answered_unique_in_cycle' => $cycleState['answered_unique_in_cycle'],
                'questions_answered_total' => $latestSnapshot ? $latestSnapshot->questions_answered_cumulative : 0,
                'valid_answers_total' => $latestSnapshot ? $latestSnapshot->valid_answers_cumulative : 0,
                'null_answers_total' => $latestSnapshot ? $latestSnapshot->null_answers_cumulative : 0,
                'completeness_percentage' => $latestSnapshot ? (float) $latestSnapshot->completeness_percentage : 0.0,
            ],
            'summary_narrative' => $latestSnapshot
                ? $latestSnapshot->parent_summary
                : "{$child->nickname} belum menyelesaikan sesi Kenali Minatku pada kelompok kelas {$activeViewBand} SD. Ajak {$child->nickname} mencoba sesi pertama (11 pertanyaan ringan, 1 per bidang) di Child Mode.",
            'domains' => $domainCards,
            'riasec_domains' => array_values(array_filter($domainCards, fn ($d) => $d['domain_group'] === InterestExplorationDomain::GROUP_RIASEC)),
            'context_domains' => array_values(array_filter($domainCards, fn ($d) => $d['domain_group'] === InterestExplorationDomain::GROUP_CONTEXT)),
            'emerging_domains' => $emergingDomains,
            'needs_exploration_domains' => $needsExplorationDomains,
            'trend_over_time' => $trendOverTime,
            'sessions_history' => $allSessionsDesc,
            'recommended_activities' => $activityIdeas,
            'home_recommendations_integrated' => true,
            'scoring_methodology' => [
                'formula' => 'Skor bidang = (Total nilai respons valid / (Jumlah respons valid × 3)) × 100',
                'min_valid_for_tendency' => self::MIN_VALID_FOR_TENDENCY,
                'pdf_recommended_min_valid' => self::PDF_RECOMMENDED_MIN_VALID,
                'no_double_counting_note' => 'Setiap pertanyaan hanya dihitung pada 1 bidang utamanya. Lima bidang konteks tambahan (Alam, Olahraga, Teknologi, Kesehatan, Budaya) bukan tipe RIASEC baru dan tidak menggandakan skor RIASEC.',
                'null_note' => self::NULL_RESPONSE_NOTE,
                'low_interest_note' => self::LOW_INTEREST_NOTE,
                'disclaimer' => self::EXPLORATION_DISCLAIMER,
            ],
        ];
    }

    /**
     * Detailed answers & snapshot for a single completed session (Parent view).
     */
    public function getParentSessionDetail(ChildProfile $child, InterestExplorationSession $session): array
    {
        $this->assertSessionOwnership($child, $session);

        if ($session->status !== InterestExplorationSession::STATUS_COMPLETED) {
            throw ValidationException::withMessages([
                'session' => ['Detail hasil hanya tersedia untuk sesi yang sudah selesai.'],
            ]);
        }

        $session->loadMissing(['answers.domain', 'snapshot']);

        return [
            'id' => $session->id,
            'child_profile_id' => $session->child_profile_id,
            'grade_level' => $session->grade_level_snapshot,
            'grade_band' => $session->grade_band_snapshot,
            'cycle_number' => $session->cycle_number,
            'session_in_cycle' => $session->session_in_cycle,
            'total_questions' => $session->total_questions,
            'answered_count' => $session->answered_count,
            'valid_answered_count' => $session->valid_answered_count,
            'null_answered_count' => $session->null_answered_count,
            'started_at' => $session->started_at?->toIso8601String(),
            'completed_at' => $session->completed_at?->toIso8601String(),
            'parent_summary' => $session->snapshot?->parent_summary,
            'completeness_percentage' => $session->snapshot ? (float) $session->snapshot->completeness_percentage : null,
            'answers' => $session->answers->sortBy('question_order')->map(fn (InterestExplorationAnswer $a) => [
                'order' => $a->question_order,
                'question_code' => $a->question_code_snapshot,
                'question_text' => $a->question_text_snapshot,
                'domain_code' => $a->domain_code,
                'domain_name' => $a->domain?->name ?? $a->domain_code,
                'domain_group' => $a->domain?->domain_group ?? InterestExplorationDomain::GROUP_RIASEC,
                'response_code' => $a->response_code,
                'response_label' => $a->response_label_snapshot,
                'response_score' => $a->numeric_score, // NULL stays strictly null!
                'is_counted' => $a->numeric_score !== null,
                'answered_at' => $a->answered_at?->toIso8601String(),
            ])->values()->all(),
        ];
    }

    public function assertSessionOwnership(ChildProfile $child, InterestExplorationSession $session): void
    {
        if ((int) $session->child_profile_id !== (int) $child->id) {
            throw new NotFoundHttpException('Sesi Kenali Minatku tidak ditemukan untuk profil anak ini.');
        }
    }

    /**
     * @return array<int, true>
     */
    private function getAnsweredQuestionIdsForCycle(int $childProfileId, string $band, int $cycleNumber): array
    {
        $ids = DB::table('interest_exploration_answers as a')
            ->join('interest_exploration_sessions as s', 's.id', '=', 'a.session_id')
            ->where('a.child_profile_id', $childProfileId)
            ->where('s.grade_band_snapshot', $band)
            ->where('s.cycle_number', $cycleNumber)
            ->where('s.status', InterestExplorationSession::STATUS_COMPLETED)
            ->whereNotNull('a.question_id')
            ->distinct()
            ->pluck('a.question_id')
            ->all();

        $set = [];
        foreach ($ids as $id) {
            $set[(int) $id] = true;
        }

        return $set;
    }

    private function interpretDomain(
        InterestExplorationDomain $domain,
        int $validCount,
        int $nullCount,
        ?float $score
    ): array {
        if ($validCount === 0 || $score === null) {
            $desc = $nullCount > 0
                ? "Anak memilih \"Belum tahu / belum pernah mencoba\" pada {$nullCount} pertanyaan {$domain->short_name}. Ini bukan minat rendah; anak hanya perlu kesempatan mengenal aktivitasnya."
                : "Belum ada jawaban pada bidang {$domain->short_name}.";

            return [
                'sufficiency_level' => 'insufficient_data',
                'interpretation_code' => 'insufficient_data',
                'interpretation_label' => 'Data belum cukup',
                'interpretation_description' => $desc,
                'can_show_tendency' => false,
                'meets_pdf_threshold' => false,
            ];
        }

        if ($validCount === 1) {
            $nullSuffix = $nullCount > 0 ? " ({$nullCount} lainnya belum pernah dicoba)" : '';

            return [
                'sufficiency_level' => 'early_signal',
                'interpretation_code' => 'early_signal',
                'interpretation_label' => 'Sinyal awal',
                'interpretation_description' => "Baru tersedia 1 jawaban bernilai{$nullSuffix}. Belum cukup untuk menyimpulkan kecenderungan; lanjutkan sesi berikutnya agar pola lebih jelas.",
                'can_show_tendency' => false,
                'meets_pdf_threshold' => false,
            ];
        }

        if ($validCount === 2) {
            if ($score >= 66.67) {
                return [
                    'sufficiency_level' => 'emerging_tendency',
                    'interpretation_code' => 'emerging_tendency',
                    'interpretation_label' => 'Kecenderungan mulai terlihat',
                    'interpretation_description' => "Dari 2 jawaban bernilai, anak mulai menunjukkan ketertarikan pada {$domain->short_name}. Catatan panduan PDF: ≥ 3 jawaban bernilai akan membuat gambaran lebih mantap.",
                    'can_show_tendency' => true,
                    'meets_pdf_threshold' => false,
                ];
            }
            if ($score >= 33.33) {
                return [
                    'sufficiency_level' => 'emerging_tendency',
                    'interpretation_code' => 'early_signal',
                    'interpretation_label' => 'Sinyal awal',
                    'interpretation_description' => "Respons pada 2 pertanyaan {$domain->short_name} masih bervariasi. Lanjutkan eksplorasi untuk melihat aktivitas mana yang paling menarik.",
                    'can_show_tendency' => true,
                    'meets_pdf_threshold' => false,
                ];
            }

            return [
                'sufficiency_level' => 'emerging_tendency',
                'interpretation_code' => 'low_current_interest',
                'interpretation_label' => 'Belum tertarik saat ini',
                'interpretation_description' => "Pada 2 pertanyaan awal, anak belum menunjukkan ketertarikan pada {$domain->short_name}. Hal ini bukan bukti ketidakmampuan dan dapat berubah seiring pengalaman.",
                'can_show_tendency' => true,
                'meets_pdf_threshold' => false,
            ];
        }

        // $validCount >= 3 (meets both Prompt >= 2 and PDF p.25 >= 3!)
        if ($score >= 72.0) {
            return [
                'sufficiency_level' => 'sufficient',
                'interpretation_code' => 'consistent_interest',
                'interpretation_label' => 'Ketertarikan cukup konsisten',
                'interpretation_description' => "Dari {$validCount} jawaban bernilai lintas sesi, anak cukup konsisten menunjukkan ketertarikan mencoba kegiatan {$domain->short_name}. Tetap merupakan indikator eksplorasi awal, bukan label permanen.",
                'can_show_tendency' => true,
                'meets_pdf_threshold' => true,
            ];
        }
        if ($score >= 50.0) {
            return [
                'sufficiency_level' => 'sufficient',
                'interpretation_code' => 'emerging_tendency',
                'interpretation_label' => 'Kecenderungan mulai terlihat',
                'interpretation_description' => "Dari {$validCount} jawaban bernilai, ketertarikan pada {$domain->short_name} mulai terlihat secara bertahap. Coba kenalkan variasi aktivitas yang santai.",
                'can_show_tendency' => true,
                'meets_pdf_threshold' => true,
            ];
        }
        if ($score >= 25.0) {
            return [
                'sufficiency_level' => 'sufficient',
                'interpretation_code' => 'early_signal',
                'interpretation_label' => 'Sinyal awal',
                'interpretation_description' => "Anak tertarik pada sebagian kecil kegiatan {$domain->short_name} dari {$validCount} jawaban bernilai. Biarkan anak mengeksplorasi tanpa paksaan.",
                'can_show_tendency' => true,
                'meets_pdf_threshold' => true,
            ];
        }

        return [
            'sufficiency_level' => 'sufficient',
            'interpretation_code' => 'low_current_interest',
            'interpretation_label' => 'Belum tertarik saat ini',
            'interpretation_description' => "Saat ini anak belum banyak tertarik pada kegiatan {$domain->short_name} ({$validCount} jawaban bernilai). Jangan dianggap kelemahan—minat dapat tumbuh kapan saja.",
            'can_show_tendency' => true,
            'meets_pdf_threshold' => true,
        ];
    }

    /**
     * @param  array<int, array<string, mixed>>  $sessionBreakdown
     * @param  array<int, array<string, mixed>>  $emergingDomains
     */
    private function buildKidSummary(
        string $nickname,
        string $band,
        array $sessionBreakdown,
        array $emergingDomains,
        int $sessionInCycle
    ): string {
        $parts = ["Hebat, {$nickname}! Kamu sudah menyelesaikan sesi ke-{$sessionInCycle} untuk mengenali hal-hal yang menarik bagimu."];

        if (count($emergingDomains) > 0) {
            $labels = array_map(fn ($d) => mb_strtolower((string) $d['kid_label'], 'UTF-8'), array_slice($emergingDomains, 0, 2));
            $parts[] = 'Sepertinya kamu mulai tertarik pada kegiatan ' . implode(' dan ', $labels) . '.';
        } else {
            $excitedNow = array_values(array_filter(
                $sessionBreakdown,
                fn ($x) => ($x['response_code'] ?? '') === InterestExplorationQuestion::RESPONSE_VERY_INTERESTED
            ));
            if (count($excitedNow) > 0) {
                $labels = array_map(fn ($d) => mb_strtolower((string) $d['domain_kid_label'], 'UTF-8'), array_slice($excitedNow, 0, 2));
                $parts[] = 'Di sesi ini, kamu tampak bersemangat ingin mencoba ' . implode(' dan ', $labels) . '. Yuk lanjutkan sesi berikutnya agar ceritamu makin lengkap!';
            } else {
                $parts[] = 'Tidak apa-apa kalau masih banyak hal yang belum pernah dicoba! Semua pengalaman baru bisa dipelajari pelan-pelan.';
            }
        }

        if ($band === ChildProfile::BAND_1_2) {
            $parts[] = 'Ajak Ayah atau Ibu mencoba satu kegiatan seru di rumah, ya!';
        }

        return implode(' ', $parts);
    }

    /**
     * @param  array<int, array<string, mixed>>  $emergingDomains
     * @param  array<int, array<string, mixed>>  $needsExplorationDomains
     */
    private function buildParentSummary(
        string $nickname,
        string $band,
        int $sessionsCount,
        int $validTotal,
        int $nullTotal,
        array $emergingDomains,
        array $needsExplorationDomains
    ): string {
        $parts = [
            "Dari {$sessionsCount} sesi Kenali Minatku (Kelompok Kelas {$band} SD), tercatat {$validTotal} respons bernilai dan {$nullTotal} respons \"belum tahu / belum pernah mencoba\" (tidak dihitung sebagai nilai 0).",
        ];

        if (count($emergingDomains) > 0) {
            $topNames = array_map(
                fn ($d) => "{$d['short_name']} ({$d['interest_score']}%, {$d['valid_answers_count']} respons valid)",
                array_slice($emergingDomains, 0, 3)
            );
            $parts[] = "{$nickname} mulai menunjukkan ketertarikan pada " . implode(', ', $topNames) . '.';
        } else {
            $parts[] = 'Karena jumlah jawaban bernilai per bidang masih terbatas (di bawah minimal 2 respons valid per bidang), hasil saat ini masih berupa sinyal eksplorasi awal.';
        }

        if ($nullTotal > 0 && count($needsExplorationDomains) > 0) {
            $parts[] = 'Beberapa bidang masih memiliki respons "belum pernah mencoba" yang menarik untuk dikenalkan melalui aktivitas santai di rumah.';
        }

        $parts[] = 'Gunakan hasil ini sebagai panduan diskusi dan stimulasi awal, bukan penilaian kemampuan atau label bakat permanen.';

        return implode(' ', $parts);
    }

    /**
     * Track how each domain's cumulative score evolved across completed snapshots.
     *
     * @param  Collection<int, InterestExplorationSnapshot>  $snapshots
     * @return array<string, mixed>
     */
    private function buildDomainTrendSeries(Collection $snapshots): array
    {
        if ($snapshots->count() < 2) {
            return [
                'has_trend' => false,
                'snapshot_count' => $snapshots->count(),
                'note' => 'Minimal dibutuhkan 2 sesi selesai pada kelompok kelas yang sama untuk melihat perubahan kecenderungan dari waktu ke waktu.',
                'domains' => [],
            ];
        }

        $byCode = [];
        foreach ($snapshots as $snap) {
            foreach (($snap->cumulative_domain_scores ?? []) as $row) {
                $code = (string) ($row['code'] ?? '');
                if ($code === '') {
                    continue;
                }
                $byCode[$code]['code'] = $code;
                $byCode[$code]['short_name'] = (string) ($row['short_name'] ?? $code);
                $byCode[$code]['color_hex'] = (string) ($row['color_hex'] ?? '#2563EB');
                $byCode[$code]['points'][] = [
                    'session_id' => $snap->session_id,
                    'session_label' => "S{$snap->session_in_cycle} (C{$snap->cycle_number})",
                    'score' => $row['interest_score'] !== null ? (float) $row['interest_score'] : null,
                    'valid_count' => (int) ($row['valid_answers_count'] ?? 0),
                    'null_count' => (int) ($row['null_answers_count'] ?? 0),
                    'calculated_at' => $snap->calculated_at?->toIso8601String(),
                ];
            }
        }

        $items = [];
        foreach ($byCode as $entry) {
            $scoredPoints = array_values(array_filter($entry['points'], fn ($p) => $p['score'] !== null));
            if (count($scoredPoints) < 2) {
                continue;
            }
            $first = $scoredPoints[0]['score'];
            $last = $scoredPoints[count($scoredPoints) - 1]['score'];
            $delta = round($last - $first, 2);

            $direction = $delta >= 8.0 ? 'up' : ($delta <= -8.0 ? 'down' : 'steady');
            $directionLabel = match ($direction) {
                'up' => 'Ketertarikan Menguat',
                'down' => 'Ketertarikan Berubah / Bergeser',
                default => 'Relatif Stabil',
            };

            $items[] = [
                'code' => $entry['code'],
                'short_name' => $entry['short_name'],
                'color_hex' => $entry['color_hex'],
                'first_score' => $first,
                'latest_score' => $last,
                'delta' => $delta,
                'direction' => $direction,
                'direction_label' => $directionLabel,
                'points' => array_slice($entry['points'], -8),
            ];
        }

        return [
            'has_trend' => count($items) > 0,
            'snapshot_count' => $snapshots->count(),
            'note' => 'Menampilkan perubahan skor kumulatif per bidang lintas sesi. Perubahan wajar terjadi karena minat anak berkembang sesuai pengalaman baru.',
            'domains' => $items,
        ];
    }

    /**
     * Build diverse, age-adapted activity suggestions linking to existing HomeActivityTemplate bank
     * without locking the child into a single domain or career.
     *
     * @param  array<int, array<string, mixed>>  $domainScores
     * @return array<int, array<string, mixed>>
     */
    private function buildBalancedActivityIdeas(string $gradeBand, array $domainScores, int $limit = 6): array
    {
        $domainsByCode = InterestExplorationDomain::query()
            ->where('is_active', true)
            ->get()
            ->keyBy('code');

        $templatesByCategory = HomeActivityTemplate::query()
            ->where('is_active', true)
            ->where('grade_band', $gradeBand)
            ->orderBy('sort_order')
            ->get()
            ->groupBy('category_code');

        // Pick top emerging domains (up to 3) + domains with high NULL / not yet explored (to invite broad exposure!)
        $emerging = array_values(array_filter(
            $domainScores,
            fn ($d) => ($d['can_show_tendency'] ?? false) && ($d['interest_score'] ?? 0) >= 50.0
        ));
        usort($emerging, fn ($a, $b) => ($b['interest_score'] ?? 0) <=> ($a['interest_score'] ?? 0));

        $unexplored = array_values(array_filter(
            $domainScores,
            fn ($d) => ($d['null_answers_count'] ?? 0) > 0 || ($d['valid_answers_count'] ?? 0) < self::MIN_VALID_FOR_TENDENCY
        ));
        usort($unexplored, fn ($a, $b) => ($b['null_answers_count'] ?? 0) <=> ($a['null_answers_count'] ?? 0));

        $pickedCodes = [];
        $ideas = [];

        $addIdea = function (string $code, string $reasonBadge, string $reasonText) use (
            &$pickedCodes,
            &$ideas,
            $domainsByCode,
            $templatesByCategory,
            $gradeBand
        ): void {
            if (isset($pickedCodes[$code])) {
                return;
            }
            /** @var ?InterestExplorationDomain $dom */
            $dom = $domainsByCode->get($code);
            if (! $dom) {
                return;
            }
            $pickedCodes[$code] = true;

            $bandActivities = ($dom->sample_activities[$gradeBand] ?? []);
            $catCodes = $dom->mapped_home_category_codes ?? [];
            /** @var ?HomeActivityTemplate $linkedTemplate */
            $linkedTemplate = null;
            foreach ($catCodes as $cc) {
                $pool = $templatesByCategory->get($cc);
                if ($pool && $pool->isNotEmpty()) {
                    $linkedTemplate = $pool->first();
                    break;
                }
            }

            $ideas[] = [
                'domain_code' => $dom->code,
                'domain_short_name' => $dom->short_name,
                'domain_kid_label' => $dom->kid_label,
                'color_hex' => $dom->color_hex,
                'reason_badge' => $reasonBadge,
                'reason' => $reasonText,
                'activities' => array_slice($bandActivities, 0, 3),
                'linked_home_template' => $linkedTemplate ? [
                    'id' => $linkedTemplate->id,
                    'code' => $linkedTemplate->code,
                    'title' => $linkedTemplate->title,
                    'category_name' => $linkedTemplate->category_name,
                    'duration_label' => $linkedTemplate->duration_label,
                ] : null,
            ];
        };

        foreach (array_slice($emerging, 0, 3) as $em) {
            $addIdea(
                (string) $em['code'],
                'Mendukung Ketertarikan',
                "Anak mulai tertarik pada {$em['short_name']} ({$em['interest_score']}%, {$em['valid_answers_count']} respons valid)."
            );
        }

        foreach ($unexplored as $un) {
            if (count($ideas) >= $limit) {
                break;
            }
            $nullCnt = (int) ($un['null_answers_count'] ?? 0);
            $reason = $nullCnt > 0
                ? "Terdapat {$nullCnt} aktivitas {$un['short_name']} yang belum pernah dicoba anak—bagus untuk memperluas pengalaman!"
                : "Variasi eksplorasi agar anak mengenal beragam bidang selain minat utamanya.";
            $addIdea((string) $un['code'], 'Eksplorasi Pengalaman Baru', $reason);
        }

        // Fill remaining slots across diverse domains so we NEVER suggest only 1 domain
        foreach ($domainsByCode as $code => $dom) {
            if (count($ideas) >= $limit) {
                break;
            }
            $addIdea((string) $code, 'Variasi Eksplorasi', "Menjaga keseimbangan pengalaman lintas bidang untuk Kelas {$gradeBand} SD.");
        }

        return $ideas;
    }

    /**
     * @template T
     * @param  array<int, T>  $items
     * @return array<int, T>
     */
    private function secureShuffle(array $items): array
    {
        $list = array_values($items);
        $n = count($list);
        for ($i = $n - 1; $i > 0; $i--) {
            $j = random_int(0, $i);
            [$list[$i], $list[$j]] = [$list[$j], $list[$i]];
        }

        return $list;
    }
}
