<?php

namespace App\Services;

use App\Models\AbilityBankAnswer;
use App\Models\AbilityBankQuestion;
use App\Models\AbilityBankSession;
use App\Models\ChildActivityLog;
use App\Models\ChildProfile;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class AbilityQuestionBankService
{
    public const MIN_SESSION_QUESTIONS = 3;
    public const MAX_SESSION_QUESTIONS = 30;
    public const DEFAULT_SESSION_QUESTIONS = 10;

    public const PRESET_QUESTION_COUNTS = [5, 10, 15, 20];

    public const MASTERED_THRESHOLD = 80.0;
    public const DEVELOPING_THRESHOLD = 65.0;

    /**
     * Child Mode overview strictly scoped to the child's exact grade_level (1..6).
     */
    public function getChildOverview(ChildProfile $child): array
    {
        $grade = (int) $child->grade_level;

        $allGradeQuestions = AbilityBankQuestion::query()
            ->select(['id', 'subject', 'topic', 'difficulty', 'review_status', 'is_active', 'is_enrichment'])
            ->forExactGrade($grade)
            ->get();

        $activeQuestions = $allGradeQuestions->filter(
            fn (AbilityBankQuestion $q) => $q->is_active && $q->review_status === AbilityBankQuestion::STATUS_ACTIVE
        );
        $draftCount = $allGradeQuestions->where('review_status', AbilityBankQuestion::STATUS_DRAFT)->count();
        $needsRevisionCount = $allGradeQuestions->where('review_status', AbilityBankQuestion::STATUS_NEEDS_REVISION)->count();
        $activeCount = $activeQuestions->count();

        $seenMap = $this->getChildSeenQuestionTimestamps($child->id);
        $activeIds = $activeQuestions->pluck('id')->all();
        $answeredUniqueCount = count(array_intersect($activeIds, array_keys($seenMap)));
        $freshActiveCount = max(0, $activeCount - $answeredUniqueCount);

        $orderedSubjects = array_values(array_unique(array_merge(
            array_keys(AbilityBankQuestion::SUBJECT_QUOTAS_PER_GRADE),
            $allGradeQuestions->pluck('subject')->unique()->values()->all()
        )));

        $subjectsSummary = [];
        foreach ($orderedSubjects as $subject) {
            $subjAll = $allGradeQuestions->where('subject', $subject);
            if ($subjAll->isEmpty()) {
                continue;
            }
            $subjActive = $activeQuestions->where('subject', $subject);
            $subjActiveIds = $subjActive->pluck('id')->all();
            $subjSeen = count(array_intersect($subjActiveIds, array_keys($seenMap)));

            $topics = $subjActive
                ->groupBy('topic')
                ->map(fn (Collection $items, string $topic) => [
                    'topic' => $topic,
                    'active_count' => $items->count(),
                ])
                ->sortBy('topic')
                ->values()
                ->all();

            $difficulties = [];
            foreach (AbilityBankQuestion::ALLOWED_DIFFICULTIES as $diff) {
                $difficulties[$diff] = $subjActive->where('difficulty', $diff)->count();
            }

            $subjectsSummary[] = [
                'subject' => $subject,
                'skill_domain' => AbilityBankQuestion::resolveSkillDomain($subject),
                'is_enrichment' => AbilityBankQuestion::resolveIsEnrichment($grade, $subject),
                'total_count' => $subjAll->count(),
                'active_count' => $subjActive->count(),
                'fresh_active_count' => max(0, $subjActive->count() - $subjSeen),
                'draft_count' => $subjAll->where('review_status', AbilityBankQuestion::STATUS_DRAFT)->count(),
                'needs_revision_count' => $subjAll->where('review_status', AbilityBankQuestion::STATUS_NEEDS_REVISION)->count(),
                'difficulties' => $difficulties,
                'topics' => $topics,
            ];
        }

        $difficultyTotals = [];
        foreach (AbilityBankQuestion::ALLOWED_DIFFICULTIES as $diff) {
            $difficultyTotals[$diff] = $activeQuestions->where('difficulty', $diff)->count();
        }

        $inProgress = AbilityBankSession::query()
            ->where('child_profile_id', $child->id)
            ->where('status', AbilityBankSession::STATUS_IN_PROGRESS)
            ->where('grade_level_snapshot', $grade)
            ->latest('started_at')
            ->first();

        $completedCount = AbilityBankSession::query()
            ->where('child_profile_id', $child->id)
            ->where('status', AbilityBankSession::STATUS_COMPLETED)
            ->count();

        $recentSessions = AbilityBankSession::query()
            ->where('child_profile_id', $child->id)
            ->where('status', AbilityBankSession::STATUS_COMPLETED)
            ->latest('completed_at')
            ->limit(10)
            ->get()
            ->map(fn (AbilityBankSession $s) => $this->formatSessionSummary($s))
            ->values()
            ->all();

        $availabilityMessage = null;
        if ($activeCount === 0) {
            if ($draftCount > 0 || $needsRevisionCount > 0) {
                $availabilityMessage = "Belum ada soal aktif untuk Kelas {$grade} SD. Saat ini terdapat {$draftCount} soal draf dan {$needsRevisionCount} soal perlu perbaikan yang masih menunggu tinjauan & pengaktifan Admin/Guru.";
            } else {
                $availabilityMessage = "Belum ada bank soal tersedia untuk Kelas {$grade} SD. Silakan hubungi Admin untuk mengimpor soal.";
            }
        } elseif ($activeCount < self::MIN_SESSION_QUESTIONS) {
            $availabilityMessage = "Baru tersedia {$activeCount} soal aktif untuk Kelas {$grade} SD (minimal " . self::MIN_SESSION_QUESTIONS . " soal untuk memulai sesi latihan). {$draftCount} soal draf menunggu aktivasi Admin/Guru.";
        }

        return [
            'child' => [
                'id' => $child->id,
                'nickname' => $child->nickname,
                'grade_level' => $grade,
                'grade_band' => $child->grade_band,
                'audio_enabled' => $child->audio_enabled,
                'total_stars' => $child->total_stars,
            ],
            'module_title' => "Latihan Bank Soal Kelas {$grade} SD",
            'module_subtitle' => 'Soal pilihan ganda acak khusus untuk kelasmu! Tidak akan tercampur dengan kelas lain.',
            'pool' => [
                'grade_level' => $grade,
                'total_for_grade' => $allGradeQuestions->count(),
                'active_count' => $activeCount,
                'fresh_active_count' => $freshActiveCount,
                'answered_unique_count' => $answeredUniqueCount,
                'draft_count' => $draftCount,
                'needs_revision_count' => $needsRevisionCount,
                'enrichment_active_count' => $activeQuestions->where('is_enrichment', true)->count(),
                'difficulties' => $difficultyTotals,
                'can_start' => $activeCount >= self::MIN_SESSION_QUESTIONS,
                'min_questions' => self::MIN_SESSION_QUESTIONS,
                'max_questions' => self::MAX_SESSION_QUESTIONS,
                'preset_counts' => self::PRESET_QUESTION_COUNTS,
                'availability_message' => $availabilityMessage,
            ],
            'subjects' => $subjectsSummary,
            'in_progress_session' => $inProgress ? [
                'id' => $inProgress->id,
                'grade_level' => $inProgress->grade_level_snapshot,
                'subject_filter' => $inProgress->subject_filter,
                'topic_filter' => $inProgress->topic_filter,
                'difficulty_filter' => $inProgress->difficulty_filter,
                'question_count' => $inProgress->question_count_actual,
                'answered_count' => $inProgress->answered_count,
                'current_question_index' => $inProgress->current_question_index,
                'started_at' => $inProgress->started_at?->toIso8601String(),
                'last_saved_at' => $inProgress->last_saved_at?->toIso8601String(),
            ] : null,
            'completed_sessions_count' => $completedCount,
            'recent_sessions' => $recentSessions,
            'notice' => 'Latihan ini menggunakan bank soal internal RuangTumbuh yang disetujui Admin/Guru untuk membantu mengenal kemampuan dan topik belajar anak — bukan ujian resmi sekolah.',
        ];
    }

    /**
     * Start a new randomized, anti-repeat, grade-exact practice session (or resume existing).
     *
     * @param  array<string, mixed>  $options
     * @return array{session: AbilityBankSession, resumed: bool}
     */
    public function startSession(ChildProfile $child, array $options = []): array
    {
        $grade = (int) $child->grade_level;
        $forceNew = (bool) ($options['force_new'] ?? false);
        $allowRepeat = (bool) ($options['allow_repeat'] ?? false);
        $subject = isset($options['subject']) && trim((string) $options['subject']) !== ''
            ? trim((string) $options['subject'])
            : null;
        $topic = isset($options['topic']) && trim((string) $options['topic']) !== ''
            ? trim((string) $options['topic'])
            : null;
        $difficulty = isset($options['difficulty']) && trim((string) $options['difficulty']) !== ''
            ? trim((string) $options['difficulty'])
            : null;

        $subjectDistribution = null;
        if (! empty($options['subject_distribution']) && is_array($options['subject_distribution'])) {
            $cleaned = [];
            foreach ($options['subject_distribution'] as $subjKey => $cnt) {
                $subjName = trim((string) $subjKey);
                $countInt = (int) $cnt;
                if ($subjName !== '' && $countInt > 0) {
                    $cleaned[$subjName] = $countInt;
                }
            }
            if (count($cleaned) > 0) {
                $subjectDistribution = $cleaned;
            }
        }

        $requestedCount = $subjectDistribution !== null
            ? array_sum($subjectDistribution)
            : (int) ($options['question_count'] ?? self::DEFAULT_SESSION_QUESTIONS);

        if ($requestedCount < self::MIN_SESSION_QUESTIONS || $requestedCount > self::MAX_SESSION_QUESTIONS) {
            throw ValidationException::withMessages([
                'question_count' => [
                    'Jumlah soal per sesi harus antara ' . self::MIN_SESSION_QUESTIONS . ' sampai ' . self::MAX_SESSION_QUESTIONS . ' soal.',
                ],
            ]);
        }

        $rawKey = $options['idempotency_key'] ?? null;
        $idempotencyKey = is_string($rawKey) && trim($rawKey) !== ''
            ? substr(trim($rawKey), 0, 100)
            : null;

        return DB::transaction(function () use (
            $child,
            $grade,
            $forceNew,
            $allowRepeat,
            $subject,
            $topic,
            $difficulty,
            $subjectDistribution,
            $requestedCount,
            $idempotencyKey
        ): array {
            if ($idempotencyKey !== null) {
                $byKey = AbilityBankSession::query()
                    ->where('child_profile_id', $child->id)
                    ->where('idempotency_key', $idempotencyKey)
                    ->first();
                if ($byKey !== null) {
                    return ['session' => $byKey, 'resumed' => true];
                }
            }

            $existing = AbilityBankSession::query()
                ->where('child_profile_id', $child->id)
                ->where('status', AbilityBankSession::STATUS_IN_PROGRESS)
                ->where('grade_level_snapshot', $grade)
                ->lockForUpdate()
                ->latest('started_at')
                ->first();

            if ($existing !== null) {
                if ($forceNew) {
                    $existing->update(['status' => AbilityBankSession::STATUS_ABANDONED]);
                } else {
                    return ['session' => $existing, 'resumed' => true];
                }
            }

            $seenMap = $this->getChildSeenQuestionTimestamps($child->id);

            if ($subjectDistribution !== null) {
                $selected = $this->selectBySubjectDistribution(
                    $grade,
                    $subjectDistribution,
                    $difficulty,
                    $seenMap,
                    $allowRepeat
                );
            } else {
                $selected = $this->selectBalancedQuestions(
                    $grade,
                    $requestedCount,
                    $subject,
                    $topic,
                    $difficulty,
                    $seenMap,
                    $allowRepeat
                );
            }

            // Final cryptographically random Fisher-Yates shuffle of presentation order
            $selected = $this->secureShuffle($selected);

            // Defensive assertion: guarantee ZERO duplicate IDs & EXACT grade match inside one session
            $uniqueIds = [];
            $snapshot = [];
            foreach ($selected as $idx => $q) {
                /** @var AbilityBankQuestion $q */
                if ((int) $q->grade_level !== $grade) {
                    throw ValidationException::withMessages([
                        'grade_level' => ["Soal #{$q->id} tidak sesuai dengan Kelas {$grade} anak."],
                    ]);
                }
                if (isset($uniqueIds[$q->id])) {
                    continue;
                }
                $uniqueIds[$q->id] = true;

                $snapshot[] = [
                    'order' => count($snapshot) + 1,
                    'question_id' => $q->id,
                    'code' => sprintf('K%d-#%d', $q->grade_level, $q->source_question_number),
                    'grade_level' => (int) $q->grade_level,
                    'source_question_number' => (int) $q->source_question_number,
                    'subject' => $q->subject,
                    'topic' => $q->topic,
                    'difficulty' => $q->difficulty,
                    'is_enrichment' => (bool) $q->is_enrichment,
                    'question_text' => $q->question_text,
                    'options' => [
                        'A' => $q->option_a,
                        'B' => $q->option_b,
                        'C' => $q->option_c,
                        'D' => $q->option_d,
                    ],
                    'correct_option' => strtoupper($q->correct_option),
                    'explanation' => $q->explanation,
                ];
            }

            if (count($snapshot) < $requestedCount) {
                throw ValidationException::withMessages([
                    'question_count' => [
                        "Soal aktif unik untuk Kelas {$grade} SD tidak mencukupi ({$requestedCount} diminta, " . count($snapshot) . ' tersedia).',
                    ],
                ]);
            }

            $now = now();
            $session = AbilityBankSession::create([
                'child_profile_id' => $child->id,
                'grade_level_snapshot' => $grade,
                'grade_band_snapshot' => ChildProfile::resolveGradeBand($grade),
                'status' => AbilityBankSession::STATUS_IN_PROGRESS,
                'subject_filter' => $subject,
                'topic_filter' => $topic,
                'difficulty_filter' => $difficulty,
                'subject_distribution' => $subjectDistribution,
                'question_count_requested' => $requestedCount,
                'question_count_actual' => count($snapshot),
                'allow_repeat' => $allowRepeat,
                'questions_snapshot' => $snapshot,
                'current_question_index' => 0,
                'idempotency_key' => $idempotencyKey,
                'answered_count' => 0,
                'correct_count' => 0,
                'wrong_count' => 0,
                'started_at' => $now,
                'last_saved_at' => $now,
            ]);

            return ['session' => $session, 'resumed' => false];
        });
    }

    /**
     * Save or update one or more answers for an active session WITHOUT grading or revealing keys.
     *
     * @param  array<int, array{question_id: int, selected_option: string}>  $answers
     */
    public function saveAnswers(
        ChildProfile $child,
        AbilityBankSession $session,
        array $answers,
        ?int $currentQuestionIndex = null
    ): AbilityBankSession {
        $this->assertSessionOwnership($child, $session);

        if ($session->status === AbilityBankSession::STATUS_COMPLETED) {
            throw new ConflictHttpException('Sesi latihan sudah selesai dan tidak dapat diubah lagi.');
        }

        if ($session->status !== AbilityBankSession::STATUS_IN_PROGRESS) {
            throw ValidationException::withMessages([
                'session' => ['Sesi latihan ini tidak aktif lagi. Silakan mulai sesi baru.'],
            ]);
        }

        $snapshotById = [];
        foreach (($session->questions_snapshot ?? []) as $item) {
            $snapshotById[(int) $item['question_id']] = $item;
        }

        $normalizedAnswers = [];
        foreach ($answers as $idx => $entry) {
            $qid = (int) ($entry['question_id'] ?? 0);
            $selected = strtoupper(trim((string) ($entry['selected_option'] ?? '')));

            if (! isset($snapshotById[$qid])) {
                throw ValidationException::withMessages([
                    "answers.{$idx}.question_id" => ["Soal #{$qid} bukan bagian dari sesi latihan ini."],
                ]);
            }

            if (! in_array($selected, AbilityBankQuestion::ALLOWED_OPTIONS, true)) {
                throw ValidationException::withMessages([
                    "answers.{$idx}.selected_option" => ['Pilihan jawaban harus A, B, C, atau D.'],
                ]);
            }

            $normalizedAnswers[$qid] = $selected;
        }

        return DB::transaction(function () use ($child, $session, $snapshotById, $normalizedAnswers, $currentQuestionIndex): AbilityBankSession {
            /** @var AbilityBankSession $locked */
            $locked = AbilityBankSession::query()
                ->where('id', $session->id)
                ->lockForUpdate()
                ->firstOrFail();

            if ($locked->status === AbilityBankSession::STATUS_COMPLETED) {
                throw new ConflictHttpException('Sesi latihan sudah selesai dan tidak dapat diubah lagi.');
            }
            if ($locked->status !== AbilityBankSession::STATUS_IN_PROGRESS) {
                throw ValidationException::withMessages([
                    'session' => ['Sesi latihan ini tidak aktif lagi.'],
                ]);
            }

            foreach ($normalizedAnswers as $qid => $selected) {
                $item = $snapshotById[$qid];
                $options = $item['options'] ?? [];
                $correctOpt = strtoupper((string) ($item['correct_option'] ?? 'A'));

                // Check question still exists in table (if permanently purged, nullOnDelete safe)
                $questionExists = AbilityBankQuestion::withTrashed()->where('id', $qid)->exists();

                AbilityBankAnswer::updateOrCreate(
                    [
                        'session_id' => $locked->id,
                        'question_order' => (int) $item['order'],
                    ],
                    [
                        'child_profile_id' => $child->id,
                        'question_id' => $questionExists ? $qid : null,
                        'subject' => (string) $item['subject'],
                        'topic' => (string) $item['topic'],
                        'difficulty' => (string) $item['difficulty'],
                        'selected_option' => $selected,
                        'correct_option_snapshot' => $correctOpt,
                        'is_correct' => null, // Strictly graded server-side ONLY upon submit!
                        'question_text_snapshot' => (string) $item['question_text'],
                        'options_snapshot' => $options,
                        'selected_option_text_snapshot' => (string) ($options[$selected] ?? ''),
                        'correct_option_text_snapshot' => (string) ($options[$correctOpt] ?? ''),
                        'explanation_snapshot' => (string) ($item['explanation'] ?? ''),
                    ]
                );
            }

            $answeredCount = AbilityBankAnswer::query()
                ->where('session_id', $locked->id)
                ->count();

            $updateData = [
                'answered_count' => $answeredCount,
                'last_saved_at' => now(),
            ];

            if ($currentQuestionIndex !== null) {
                $maxIdx = max(0, $locked->question_count_actual - 1);
                $updateData['current_question_index'] = max(0, min($currentQuestionIndex, $maxIdx));
            }

            $locked->update($updateData);

            return $locked->fresh(['answers']);
        });
    }

    /**
     * Grade strictly server-side using immutable questions_snapshot and finalize session.
     * Exact formula: (jumlah jawaban benar / jumlah soal yang dijawab) * 100%.
     */
    public function submitSession(ChildProfile $child, AbilityBankSession $session): AbilityBankSession
    {
        $this->assertSessionOwnership($child, $session);

        return DB::transaction(function () use ($child, $session): AbilityBankSession {
            /** @var AbilityBankSession $locked */
            $locked = AbilityBankSession::query()
                ->where('id', $session->id)
                ->lockForUpdate()
                ->firstOrFail();

            if ($locked->status === AbilityBankSession::STATUS_COMPLETED) {
                throw new ConflictHttpException('Sesi latihan ini sudah dikirim dan dinilai sebelumnya.');
            }

            if ($locked->status !== AbilityBankSession::STATUS_IN_PROGRESS) {
                throw ValidationException::withMessages([
                    'session' => ['Sesi latihan ini sudah dibatalkan dan tidak dapat dikirim.'],
                ]);
            }

            $snapshot = $locked->questions_snapshot ?? [];
            if (count($snapshot) === 0) {
                throw ValidationException::withMessages([
                    'session' => ['Snapshot soal pada sesi ini kosong.'],
                ]);
            }

            $answersByOrder = AbilityBankAnswer::query()
                ->where('session_id', $locked->id)
                ->get()
                ->keyBy('question_order');

            $unansweredOrders = [];
            foreach ($snapshot as $item) {
                $order = (int) $item['order'];
                if (! $answersByOrder->has($order)) {
                    $unansweredOrders[] = $order;
                }
            }

            if (count($unansweredOrders) > 0) {
                $preview = implode(', ', array_slice($unansweredOrders, 0, 5));
                throw ValidationException::withMessages([
                    'answers' => [
                        'Masih ada ' . count($unansweredOrders) . " soal yang belum dijawab (nomor: {$preview}). Jawab semua soal sebelum mengirim.",
                    ],
                    'unanswered_orders' => $unansweredOrders,
                ]);
            }

            $correctCount = 0;
            $wrongCount = 0;
            $subjectStats = [];
            $topicStats = [];
            $difficultyStats = [];

            foreach ($snapshot as $item) {
                $order = (int) $item['order'];
                /** @var AbilityBankAnswer $answer */
                $answer = $answersByOrder->get($order);

                $correctOption = strtoupper((string) $item['correct_option']);
                $selectedOption = strtoupper((string) $answer->selected_option);
                $isCorrect = $selectedOption === $correctOption;

                $answer->update([
                    'correct_option_snapshot' => $correctOption,
                    'is_correct' => $isCorrect,
                ]);

                if ($isCorrect) {
                    $correctCount++;
                } else {
                    $wrongCount++;
                }

                $subj = (string) $item['subject'];
                $top = (string) $item['topic'];
                $diff = (string) $item['difficulty'];

                $subjectStats[$subj]['answered'] = ($subjectStats[$subj]['answered'] ?? 0) + 1;
                $subjectStats[$subj]['correct'] = ($subjectStats[$subj]['correct'] ?? 0) + ($isCorrect ? 1 : 0);

                $topicKey = $subj . '||' . $top;
                $topicStats[$topicKey]['subject'] = $subj;
                $topicStats[$topicKey]['topic'] = $top;
                $topicStats[$topicKey]['answered'] = ($topicStats[$topicKey]['answered'] ?? 0) + 1;
                $topicStats[$topicKey]['correct'] = ($topicStats[$topicKey]['correct'] ?? 0) + ($isCorrect ? 1 : 0);

                $difficultyStats[$diff]['answered'] = ($difficultyStats[$diff]['answered'] ?? 0) + 1;
                $difficultyStats[$diff]['correct'] = ($difficultyStats[$diff]['correct'] ?? 0) + ($isCorrect ? 1 : 0);
            }

            $answeredCount = count($snapshot);
            $scorePercentage = round(($correctCount / $answeredCount) * 100, 2);

            $subjectBreakdown = [];
            foreach ($subjectStats as $subj => $st) {
                $pct = round(($st['correct'] / $st['answered']) * 100, 2);
                $subjectBreakdown[] = [
                    'subject' => $subj,
                    'answered' => $st['answered'],
                    'correct' => $st['correct'],
                    'wrong' => $st['answered'] - $st['correct'],
                    'percentage' => $pct,
                    'mastery_level' => $this->resolveMasteryLevel($pct),
                    'mastery_label' => $this->resolveMasteryLabel($pct),
                ];
            }

            $topicBreakdown = [];
            foreach ($topicStats as $st) {
                $pct = round(($st['correct'] / $st['answered']) * 100, 2);
                $topicBreakdown[] = [
                    'subject' => $st['subject'],
                    'topic' => $st['topic'],
                    'answered' => $st['answered'],
                    'correct' => $st['correct'],
                    'wrong' => $st['answered'] - $st['correct'],
                    'percentage' => $pct,
                    'mastery_level' => $this->resolveMasteryLevel($pct),
                    'mastery_label' => $this->resolveMasteryLabel($pct),
                ];
            }

            $difficultyBreakdown = [];
            foreach (AbilityBankQuestion::ALLOWED_DIFFICULTIES as $diff) {
                if (! isset($difficultyStats[$diff])) {
                    continue;
                }
                $st = $difficultyStats[$diff];
                $difficultyBreakdown[] = [
                    'difficulty' => $diff,
                    'answered' => $st['answered'],
                    'correct' => $st['correct'],
                    'wrong' => $st['answered'] - $st['correct'],
                    'percentage' => round(($st['correct'] / $st['answered']) * 100, 2),
                ];
            }

            $completedAt = now();
            $durationSeconds = $locked->started_at
                ? max(1, (int) $locked->started_at->diffInSeconds($completedAt))
                : 0;

            // Effort-oriented stars: always rewards finishing, bonus for high mastery
            $starsEarned = 2;
            if ($scorePercentage >= 70) {
                $starsEarned++;
            }
            if ($scorePercentage >= 90) {
                $starsEarned++;
            }

            $locked->update([
                'status' => AbilityBankSession::STATUS_COMPLETED,
                'answered_count' => $answeredCount,
                'correct_count' => $correctCount,
                'wrong_count' => $wrongCount,
                'score_percentage' => $scorePercentage,
                'duration_seconds' => $durationSeconds,
                'stars_earned' => $starsEarned,
                'subject_breakdown' => $subjectBreakdown,
                'topic_breakdown' => $topicBreakdown,
                'difficulty_breakdown' => $difficultyBreakdown,
                'last_saved_at' => $completedAt,
                'completed_at' => $completedAt,
            ]);

            $child->increment('total_stars', $starsEarned);

            $scopeLabel = $locked->subject_filter ?: 'Campuran Mata Pelajaran';
            ChildActivityLog::create([
                'child_profile_id' => $child->id,
                'event_type' => 'ability_bank_completed',
                'title' => "Menyelesaikan Latihan Bank Soal ({$scopeLabel})",
                'subtitle' => "Kelas {$locked->grade_level_snapshot} SD • {$correctCount}/{$answeredCount} benar ({$scorePercentage}%)",
                'metadata' => [
                    'session_id' => $locked->id,
                    'grade_level' => $locked->grade_level_snapshot,
                    'subject_filter' => $locked->subject_filter,
                    'difficulty_filter' => $locked->difficulty_filter,
                    'answered_count' => $answeredCount,
                    'correct_count' => $correctCount,
                    'score_percentage' => $scorePercentage,
                    'stars_earned' => $starsEarned,
                ],
                'occurred_at' => $completedAt,
            ]);

            return $locked->fresh(['answers']);
        });
    }

    /**
     * Sanitized in-progress payload — STRICTLY strips answer keys, correctness, and explanations!
     */
    public function formatInProgressSessionPayload(AbilityBankSession $session): array
    {
        $session->loadMissing('answers');

        $safeQuestions = [];
        foreach (($session->questions_snapshot ?? []) as $item) {
            $opts = $item['options'] ?? [];
            $safeQuestions[] = [
                'order' => (int) $item['order'],
                'question_id' => (int) $item['question_id'],
                'code' => (string) ($item['code'] ?? ''),
                'grade_level' => (int) $item['grade_level'],
                'subject' => (string) $item['subject'],
                'topic' => (string) $item['topic'],
                'difficulty' => (string) $item['difficulty'],
                'is_enrichment' => (bool) ($item['is_enrichment'] ?? false),
                'question_text' => (string) $item['question_text'],
                'options' => [
                    ['key' => 'A', 'text' => (string) ($opts['A'] ?? '')],
                    ['key' => 'B', 'text' => (string) ($opts['B'] ?? '')],
                    ['key' => 'C', 'text' => (string) ($opts['C'] ?? '')],
                    ['key' => 'D', 'text' => (string) ($opts['D'] ?? '')],
                ],
            ];
        }

        // Saved answers ONLY contain chosen letter — NO is_correct, NO correct_option, NO explanation!
        $safeAnswers = $session->answers->map(fn (AbilityBankAnswer $a) => [
            'question_id' => $a->question_id,
            'question_order' => (int) $a->question_order,
            'selected_option' => $a->selected_option,
        ])->values()->all();

        return [
            'id' => $session->id,
            'child_profile_id' => $session->child_profile_id,
            'grade_level' => $session->grade_level_snapshot,
            'grade_band' => $session->grade_band_snapshot,
            'status' => $session->status,
            'subject_filter' => $session->subject_filter,
            'topic_filter' => $session->topic_filter,
            'difficulty_filter' => $session->difficulty_filter,
            'subject_distribution' => $session->subject_distribution,
            'allow_repeat' => $session->allow_repeat,
            'question_count' => $session->question_count_actual,
            'answered_count' => count($safeAnswers),
            'current_question_index' => $session->current_question_index,
            'started_at' => $session->started_at?->toIso8601String(),
            'last_saved_at' => $session->last_saved_at?->toIso8601String(),
            'questions' => $safeQuestions,
            'answers' => $safeAnswers,
        ];
    }

    /**
     * Completed session result + immutable post-submit pembahasan review.
     * NEVER call this for in_progress sessions!
     */
    public function formatCompletedSessionResult(AbilityBankSession $session, bool $includeReview = true): array
    {
        if ($session->status !== AbilityBankSession::STATUS_COMPLETED) {
            throw ValidationException::withMessages([
                'session' => ['Hasil dan pembahasan hanya dapat dilihat setelah sesi latihan selesai dikirim.'],
            ]);
        }

        $session->loadMissing('answers');

        $payload = [
            'id' => $session->id,
            'child_profile_id' => $session->child_profile_id,
            'grade_level' => $session->grade_level_snapshot,
            'grade_band' => $session->grade_band_snapshot,
            'status' => $session->status,
            'subject_filter' => $session->subject_filter,
            'topic_filter' => $session->topic_filter,
            'difficulty_filter' => $session->difficulty_filter,
            'question_count' => $session->question_count_actual,
            'answered_count' => $session->answered_count,
            'correct_count' => $session->correct_count,
            'wrong_count' => $session->wrong_count,
            'score_percentage' => (float) $session->score_percentage,
            'score_formula' => "({$session->correct_count} / {$session->answered_count}) × 100%",
            'duration_seconds' => $session->duration_seconds,
            'stars_earned' => $session->stars_earned,
            'started_at' => $session->started_at?->toIso8601String(),
            'completed_at' => $session->completed_at?->toIso8601String(),
            'supportive_message' => $this->buildSupportiveKidMessage((float) $session->score_percentage, $session->grade_band_snapshot),
            'subject_breakdown' => $session->subject_breakdown ?? [],
            'topic_breakdown' => $session->topic_breakdown ?? [],
            'difficulty_breakdown' => $session->difficulty_breakdown ?? [],
        ];

        if ($includeReview) {
            $payload['review_items'] = $session->answers
                ->sortBy('question_order')
                ->map(function (AbilityBankAnswer $a): array {
                    $opts = $a->options_snapshot ?? [];

                    return [
                        'order' => (int) $a->question_order,
                        'question_id' => $a->question_id,
                        'subject' => $a->subject,
                        'topic' => $a->topic,
                        'difficulty' => $a->difficulty,
                        'question_text' => $a->question_text_snapshot,
                        'options' => [
                            ['key' => 'A', 'text' => (string) ($opts['A'] ?? '')],
                            ['key' => 'B', 'text' => (string) ($opts['B'] ?? '')],
                            ['key' => 'C', 'text' => (string) ($opts['C'] ?? '')],
                            ['key' => 'D', 'text' => (string) ($opts['D'] ?? '')],
                        ],
                        'selected_option' => $a->selected_option,
                        'selected_option_text' => $a->selected_option_text_snapshot,
                        'correct_option' => $a->correct_option_snapshot,
                        'correct_option_text' => $a->correct_option_text_snapshot,
                        'is_correct' => (bool) $a->is_correct,
                        'explanation' => $a->explanation_snapshot,
                    ];
                })
                ->values()
                ->all();
        }

        return $payload;
    }

    public function formatSessionSummary(AbilityBankSession $session): array
    {
        return [
            'id' => $session->id,
            'grade_level' => $session->grade_level_snapshot,
            'status' => $session->status,
            'subject_filter' => $session->subject_filter,
            'topic_filter' => $session->topic_filter,
            'difficulty_filter' => $session->difficulty_filter,
            'question_count' => $session->question_count_actual,
            'answered_count' => $session->answered_count,
            'correct_count' => $session->correct_count,
            'wrong_count' => $session->wrong_count,
            'score_percentage' => $session->score_percentage !== null ? (float) $session->score_percentage : null,
            'duration_seconds' => $session->duration_seconds,
            'stars_earned' => $session->stars_earned,
            'difficulty_breakdown' => $session->difficulty_breakdown ?? [],
            'started_at' => $session->started_at?->toIso8601String(),
            'completed_at' => $session->completed_at?->toIso8601String(),
        ];
    }

    /**
     * Parent Dashboard academic measurement — strictly separated into:
     * (A) Nilai Pengerjaan (session_scores)
     * (B) Penguasaan Kompetensi (competency_mastery)
     * (C) Perkembangan Belajar (learning_progress — equivalent subject + difficulty only!)
     * Strictly scoped to ONE child_profile_id with ZERO simulated data.
     */
    public function buildParentAcademicProgress(ChildProfile $child, ?string $subjectFilter = null): array
    {
        $grade = (int) $child->grade_level;
        $normalizedSubject = $subjectFilter !== null && trim($subjectFilter) !== ''
            ? trim($subjectFilter)
            : null;

        $completedSessions = AbilityBankSession::query()
            ->where('child_profile_id', $child->id)
            ->where('status', AbilityBankSession::STATUS_COMPLETED)
            ->orderBy('completed_at', 'asc')
            ->with('answers')
            ->get();

        $activeBankForGrade = AbilityBankQuestion::query()
            ->publishedForChild()
            ->forExactGrade($grade)
            ->select(['subject'])
            ->get();

        $draftBankForGrade = AbilityBankQuestion::query()
            ->forExactGrade($grade)
            ->whereIn('review_status', [AbilityBankQuestion::STATUS_DRAFT, AbilityBankQuestion::STATUS_NEEDS_REVISION])
            ->count();

        $availableSubjects = array_values(array_unique(array_merge(
            array_keys(AbilityBankQuestion::SUBJECT_QUOTAS_PER_GRADE),
            $completedSessions->flatMap(fn (AbilityBankSession $s) => $s->answers->pluck('subject'))->unique()->all()
        )));

        $disclaimer = [
            'title' => 'Catatan Pengukuran Akademik Asah Kemampuanku',
            'text' => 'RuangTumbuh memisahkan Nilai Pengerjaan per sesi, Penguasaan Kompetensi per topik/mata pelajaran, dan Perkembangan Belajar pada tingkat kesulitan yang setara. Hasil ini bukan ujian resmi, bukan label permanen, dan tidak digunakan untuk membandingkan antar anak.',
            'formula_note' => 'Nilai pengerjaan = (jumlah jawaban benar / jumlah soal yang dijawab) × 100%.',
        ];

        if ($completedSessions->isEmpty()) {
            return [
                'child' => [
                    'id' => $child->id,
                    'nickname' => $child->nickname,
                    'full_name' => $child->full_name,
                    'grade_level' => $grade,
                    'grade_band' => $child->grade_band,
                ],
                'subject_filter' => $normalizedSubject,
                'available_subjects' => $availableSubjects,
                'has_data' => false,
                'bank_status' => [
                    'active_count' => $activeBankForGrade->count(),
                    'pending_review_count' => $draftBankForGrade,
                ],
                'disclaimer' => $disclaimer,
                'empty_message' => "{$child->nickname} belum menyelesaikan sesi latihan Bank Soal Asah Kemampuanku. Ajak {$child->nickname} mencoba latihan pertama di Child Mode agar hasil nilai, penguasaan topik, dan perkembangan belajar dapat ditampilkan secara nyata.",
                'session_scores' => [
                    'total_sessions' => 0,
                    'total_questions_answered' => 0,
                    'total_correct' => 0,
                    'latest_score_percentage' => null,
                    'average_session_percentage' => null,
                    'average_duration_seconds' => null,
                    'recent_sessions' => [],
                ],
                'competency_mastery' => [
                    'by_subject' => [],
                    'mastered_topics' => [],
                    'developing_topics' => [],
                    'needs_practice_topics' => [],
                    'summary_narrative' => "Belum ada data penguasaan kompetensi untuk {$child->nickname}.",
                ],
                'learning_progress' => [
                    'comparable_trends' => [],
                    'has_comparable_trend' => false,
                    'difficulty_mismatch_detected' => false,
                    'comparison_warning' => null,
                    'methodology_note' => 'Perkembangan belajar hanya membandingkan minimal 2 sesi dengan mata pelajaran dan tingkat kesulitan yang sama agar tidak menyesatkan.',
                ],
                'practice_recommendations' => [
                    [
                        'title' => "Mulai latihan awal Kelas {$grade} SD",
                        'subject' => null,
                        'topic' => null,
                        'description' => $activeBankForGrade->count() >= self::MIN_SESSION_QUESTIONS
                            ? "Tersedia {$activeBankForGrade->count()} soal aktif untuk Kelas {$grade} SD. Mulailah dengan sesi singkat 5–10 soal campuran."
                            : "Saat ini belum cukup soal aktif untuk Kelas {$grade} SD ({$activeBankForGrade->count()} aktif, {$draftBankForGrade} menunggu review Admin/Guru).",
                    ],
                ],
            ];
        }

        // Filter sessions/answers if subject filter applied
        $filteredAnswers = collect();
        $sessionScoreRows = [];

        foreach ($completedSessions as $sess) {
            $sessAnswers = $normalizedSubject !== null
                ? $sess->answers->where('subject', $normalizedSubject)
                : $sess->answers;

            if ($sessAnswers->isEmpty()) {
                continue;
            }

            $filteredAnswers = $filteredAnswers->concat($sessAnswers);

            $ansCount = $sessAnswers->count();
            $corCount = $sessAnswers->where('is_correct', true)->count();
            $pct = round(($corCount / $ansCount) * 100, 2);

            $diffMix = $sessAnswers
                ->groupBy('difficulty')
                ->map(fn (Collection $g) => $g->count())
                ->all();

            $sessionScoreRows[] = [
                'id' => $sess->id,
                'grade_level' => $sess->grade_level_snapshot,
                'subject_filter' => $sess->subject_filter,
                'topic_filter' => $sess->topic_filter,
                'difficulty_filter' => $sess->difficulty_filter,
                'is_subject_slice' => $normalizedSubject !== null && $sess->subject_filter !== $normalizedSubject,
                'answered_count' => $ansCount,
                'correct_count' => $corCount,
                'wrong_count' => $ansCount - $corCount,
                'score_percentage' => $pct,
                'overall_session_percentage' => (float) $sess->score_percentage,
                'duration_seconds' => $sess->duration_seconds,
                'difficulty_mix' => $diffMix,
                'dominant_difficulty' => $this->resolveDominantDifficulty($diffMix),
                'completed_at' => $sess->completed_at?->toIso8601String(),
            ];
        }

        if ($filteredAnswers->isEmpty()) {
            return [
                'child' => [
                    'id' => $child->id,
                    'nickname' => $child->nickname,
                    'full_name' => $child->full_name,
                    'grade_level' => $grade,
                    'grade_band' => $child->grade_band,
                ],
                'subject_filter' => $normalizedSubject,
                'available_subjects' => $availableSubjects,
                'has_data' => false,
                'bank_status' => [
                    'active_count' => $activeBankForGrade->count(),
                    'pending_review_count' => $draftBankForGrade,
                ],
                'disclaimer' => $disclaimer,
                'empty_message' => "{$child->nickname} belum mengerjakan soal untuk mata pelajaran {$normalizedSubject}.",
                'session_scores' => [
                    'total_sessions' => 0,
                    'total_questions_answered' => 0,
                    'total_correct' => 0,
                    'latest_score_percentage' => null,
                    'average_session_percentage' => null,
                    'average_duration_seconds' => null,
                    'recent_sessions' => [],
                ],
                'competency_mastery' => [
                    'by_subject' => [],
                    'mastered_topics' => [],
                    'developing_topics' => [],
                    'needs_practice_topics' => [],
                    'summary_narrative' => "Belum ada data kompetensi pada mata pelajaran {$normalizedSubject}.",
                ],
                'learning_progress' => [
                    'comparable_trends' => [],
                    'has_comparable_trend' => false,
                    'difficulty_mismatch_detected' => false,
                    'comparison_warning' => null,
                    'methodology_note' => 'Perkembangan belajar hanya membandingkan minimal 2 sesi dengan mata pelajaran dan tingkat kesulitan yang sama agar tidak menyesatkan.',
                ],
                'practice_recommendations' => [
                    [
                        'title' => "Coba latihan {$normalizedSubject}",
                        'subject' => $normalizedSubject,
                        'topic' => null,
                        'description' => "Ajak {$child->nickname} menyelesaikan satu sesi singkat {$normalizedSubject} untuk memetakan topik awal.",
                    ],
                ],
            ];
        }

        // --- (A) Nilai Pengerjaan ---
        $totalSessions = count($sessionScoreRows);
        $totalAnswered = $filteredAnswers->count();
        $totalCorrect = $filteredAnswers->where('is_correct', true)->count();
        $avgSessionPct = round(
            array_sum(array_column($sessionScoreRows, 'score_percentage')) / $totalSessions,
            2
        );
        $durations = array_values(array_filter(
            array_column($sessionScoreRows, 'duration_seconds'),
            fn ($d) => $d !== null
        ));
        $avgDuration = count($durations) > 0 ? (int) round(array_sum($durations) / count($durations)) : null;
        $latestRow = $sessionScoreRows[$totalSessions - 1];

        // Reverse for most-recent-first table display
        $recentSessionsDesc = array_reverse(array_slice($sessionScoreRows, -15));

        // --- (B) Penguasaan Kompetensi ---
        $bySubject = [];
        foreach ($filteredAnswers->groupBy('subject') as $subj => $items) {
            $ans = $items->count();
            $cor = $items->where('is_correct', true)->count();
            $pct = round(($cor / $ans) * 100, 2);
            $bySubject[] = [
                'subject' => $subj,
                'skill_domain' => AbilityBankQuestion::resolveSkillDomain($subj),
                'is_enrichment' => AbilityBankQuestion::resolveIsEnrichment($grade, $subj),
                'answered' => $ans,
                'correct' => $cor,
                'wrong' => $ans - $cor,
                'percentage' => $pct,
                'mastery_level' => $this->resolveMasteryLevel($pct),
                'mastery_label' => $this->resolveMasteryLabel($pct),
                'low_sample' => $ans < 3,
                'topics_count' => $items->pluck('topic')->unique()->count(),
            ];
        }
        usort($bySubject, fn ($a, $b) => $b['percentage'] <=> $a['percentage']);

        $masteredTopics = [];
        $developingTopics = [];
        $needsPracticeTopics = [];

        foreach ($filteredAnswers->groupBy(fn (AbilityBankAnswer $a) => $a->subject . '||' . $a->topic) as $items) {
            /** @var AbilityBankAnswer $first */
            $first = $items->first();
            $ans = $items->count();
            $cor = $items->where('is_correct', true)->count();
            $pct = round(($cor / $ans) * 100, 2);
            $level = $this->resolveMasteryLevel($pct);

            $entry = [
                'subject' => $first->subject,
                'topic' => $first->topic,
                'answered' => $ans,
                'correct' => $cor,
                'wrong' => $ans - $cor,
                'percentage' => $pct,
                'mastery_level' => $level,
                'mastery_label' => $this->resolveMasteryLabel($pct),
                'low_sample' => $ans < 2,
            ];

            if ($level === 'mastered') {
                $masteredTopics[] = $entry;
            } elseif ($level === 'developing') {
                $developingTopics[] = $entry;
            } else {
                $needsPracticeTopics[] = $entry;
            }
        }

        usort($masteredTopics, fn ($a, $b) => [$b['percentage'], $b['answered']] <=> [$a['percentage'], $a['answered']]);
        usort($developingTopics, fn ($a, $b) => [$b['percentage'], $b['answered']] <=> [$a['percentage'], $a['answered']]);
        usort($needsPracticeTopics, fn ($a, $b) => [$a['percentage'], $b['answered']] <=> [$b['percentage'], $a['answered']]);

        $summaryNarrative = $this->buildParentCompetencyNarrative(
            $child->nickname,
            $bySubject,
            $masteredTopics,
            $needsPracticeTopics
        );

        // --- (C) Perkembangan Belajar (ONLY equivalent subject + difficulty!) ---
        $seriesBuckets = [];
        foreach ($completedSessions as $sess) {
            $sessAnswers = $normalizedSubject !== null
                ? $sess->answers->where('subject', $normalizedSubject)
                : $sess->answers;

            foreach ($sessAnswers->groupBy(fn (AbilityBankAnswer $a) => $a->subject . '||' . $a->difficulty) as $key => $items) {
                /** @var AbilityBankAnswer $first */
                $first = $items->first();
                $ans = $items->count();
                $cor = $items->where('is_correct', true)->count();
                $pct = round(($cor / $ans) * 100, 2);

                $seriesBuckets[$key]['subject'] = $first->subject;
                $seriesBuckets[$key]['difficulty'] = $first->difficulty;
                $seriesBuckets[$key]['points'][] = [
                    'session_id' => $sess->id,
                    'completed_at' => $sess->completed_at?->toIso8601String(),
                    'answered' => $ans,
                    'correct' => $cor,
                    'percentage' => $pct,
                ];
            }
        }

        $comparableTrends = [];
        foreach ($seriesBuckets as $bucket) {
            $points = $bucket['points'];
            if (count($points) < 2) {
                continue;
            }
            $firstPt = $points[0];
            $lastPt = $points[count($points) - 1];
            $delta = round($lastPt['percentage'] - $firstPt['percentage'], 2);

            if ($delta >= 5.0) {
                $trendStatus = 'improving';
                $trendLabel = 'Menunjukkan Peningkatan';
            } elseif ($delta <= -5.0) {
                $trendStatus = 'needs_support';
                $trendLabel = 'Perlu Penguatan Kembali';
            } else {
                $trendStatus = 'steady';
                $trendLabel = 'Stabil / Konsisten';
            }

            $comparableTrends[] = [
                'subject' => $bucket['subject'],
                'difficulty' => $bucket['difficulty'],
                'session_count' => count($points),
                'first_percentage' => $firstPt['percentage'],
                'latest_percentage' => $lastPt['percentage'],
                'delta_percentage' => $delta,
                'trend_status' => $trendStatus,
                'trend_label' => $trendLabel,
                'points' => array_slice($points, -8),
            ];
        }

        usort($comparableTrends, fn ($a, $b) => [$a['subject'], $a['difficulty']] <=> [$b['subject'], $b['difficulty']]);

        // Detect difficulty mismatch between the two most recent sessions
        $difficultyMismatch = false;
        $comparisonWarning = null;
        if ($totalSessions >= 2) {
            $prevSess = $sessionScoreRows[$totalSessions - 2];
            $currSess = $sessionScoreRows[$totalSessions - 1];
            if ($prevSess['dominant_difficulty'] !== $currSess['dominant_difficulty']) {
                $difficultyMismatch = true;
                $comparisonWarning = "Sesi terbaru dominan tingkat '{$currSess['dominant_difficulty']}', sedangkan sesi sebelumnya dominan '{$prevSess['dominant_difficulty']}'. Jangan langsung membandingkan persentase nilai kedua sesi tersebut sebagai kenaikan atau penurunan kemampuan; gunakan grafik perbandingan setara di bawah ini.";
            }
        }

        // --- (D) Rekomendasi Latihan Lanjutan ---
        $recommendations = $this->buildParentRecommendations(
            $child->nickname,
            $grade,
            $needsPracticeTopics,
            $developingTopics,
            $bySubject,
            $activeBankForGrade
        );

        return [
            'child' => [
                'id' => $child->id,
                'nickname' => $child->nickname,
                'full_name' => $child->full_name,
                'grade_level' => $grade,
                'grade_band' => $child->grade_band,
            ],
            'subject_filter' => $normalizedSubject,
            'available_subjects' => $availableSubjects,
            'has_data' => true,
            'bank_status' => [
                'active_count' => $activeBankForGrade->count(),
                'pending_review_count' => $draftBankForGrade,
            ],
            'disclaimer' => $disclaimer,
            'session_scores' => [
                'total_sessions' => $totalSessions,
                'total_questions_answered' => $totalAnswered,
                'total_correct' => $totalCorrect,
                'latest_score_percentage' => $latestRow['score_percentage'],
                'average_session_percentage' => $avgSessionPct,
                'average_duration_seconds' => $avgDuration,
                'recent_sessions' => $recentSessionsDesc,
            ],
            'competency_mastery' => [
                'by_subject' => $bySubject,
                'mastered_topics' => $masteredTopics,
                'developing_topics' => $developingTopics,
                'needs_practice_topics' => $needsPracticeTopics,
                'summary_narrative' => $summaryNarrative,
            ],
            'learning_progress' => [
                'comparable_trends' => $comparableTrends,
                'has_comparable_trend' => count($comparableTrends) > 0,
                'difficulty_mismatch_detected' => $difficultyMismatch,
                'comparison_warning' => $comparisonWarning,
                'methodology_note' => 'Perkembangan belajar hanya dihitung dari minimal 2 sesi pada mata pelajaran dan tingkat kesulitan yang sama agar perbandingan adil dan akurat.',
            ],
            'practice_recommendations' => $recommendations,
        ];
    }

    public function assertSessionOwnership(ChildProfile $child, AbilityBankSession $session): void
    {
        if ((int) $session->child_profile_id !== (int) $child->id) {
            throw new NotFoundHttpException('Sesi latihan tidak ditemukan untuk profil anak ini.');
        }
    }

    /**
     * Map question_id => unix timestamp of the most recent completed answer for this child.
     *
     * @return array<int, int>
     */
    private function getChildSeenQuestionTimestamps(int $childProfileId): array
    {
        $rows = DB::table('ability_bank_answers as a')
            ->join('ability_bank_sessions as s', 's.id', '=', 'a.session_id')
            ->where('a.child_profile_id', $childProfileId)
            ->where('s.status', AbilityBankSession::STATUS_COMPLETED)
            ->whereNotNull('a.question_id')
            ->groupBy('a.question_id')
            ->selectRaw('a.question_id, MAX(s.completed_at) as last_seen_at')
            ->get();

        $map = [];
        foreach ($rows as $row) {
            $map[(int) $row->question_id] = $row->last_seen_at
                ? strtotime((string) $row->last_seen_at) ?: 0
                : 0;
        }

        return $map;
    }

    /**
     * @param  array<string, int>  $distribution
     * @param  array<int, int>  $seenMap
     * @return array<int, AbilityBankQuestion>
     */
    private function selectBySubjectDistribution(
        int $grade,
        array $distribution,
        ?string $difficulty,
        array $seenMap,
        bool $allowRepeat
    ): array {
        $selected = [];

        foreach ($distribution as $subject => $need) {
            $chunk = $this->selectBalancedQuestions(
                $grade,
                $need,
                $subject,
                null,
                $difficulty,
                $seenMap,
                $allowRepeat
            );
            foreach ($chunk as $q) {
                $selected[] = $q;
            }
        }

        return $selected;
    }

    /**
     * @param  array<int, int>  $seenMap
     * @return array<int, AbilityBankQuestion>
     */
    private function selectBalancedQuestions(
        int $grade,
        int $requestedCount,
        ?string $subject,
        ?string $topic,
        ?string $difficulty,
        array $seenMap,
        bool $allowRepeat
    ): array {
        $baseQuery = AbilityBankQuestion::query()
            ->publishedForChild()
            ->forExactGrade($grade);

        if ($subject !== null) {
            $baseQuery->where('subject', $subject);
        }
        if ($topic !== null) {
            $baseQuery->where('topic', $topic);
        }
        if ($difficulty !== null) {
            $baseQuery->where('difficulty', $difficulty);
        }

        $activePool = $baseQuery->get();

        if ($activePool->count() < $requestedCount) {
            $pendingQuery = AbilityBankQuestion::query()->forExactGrade($grade);
            if ($subject !== null) {
                $pendingQuery->where('subject', $subject);
            }
            if ($topic !== null) {
                $pendingQuery->where('topic', $topic);
            }
            if ($difficulty !== null) {
                $pendingQuery->where('difficulty', $difficulty);
            }
            $draftCount = (clone $pendingQuery)->where('review_status', AbilityBankQuestion::STATUS_DRAFT)->count();
            $revCount = (clone $pendingQuery)->where('review_status', AbilityBankQuestion::STATUS_NEEDS_REVISION)->count();

            $scopeParts = ["Kelas {$grade} SD"];
            if ($subject !== null) {
                $scopeParts[] = $subject;
            }
            if ($topic !== null) {
                $scopeParts[] = "topik '{$topic}'";
            }
            if ($difficulty !== null) {
                $scopeParts[] = "tingkat {$difficulty}";
            }
            $scopeText = implode(' • ', $scopeParts);

            $pendingNote = ($draftCount + $revCount) > 0
                ? " ({$draftCount} draf dan {$revCount} perlu perbaikan menunggu aktivasi Admin/Guru)."
                : '.';

            throw ValidationException::withMessages([
                'question_count' => [
                    "Soal aktif tidak mencukupi untuk {$scopeText}: diminta {$requestedCount} soal, tersedia {$activePool->count()} soal aktif{$pendingNote}",
                ],
                'error_code' => ['insufficient_active_questions'],
                'active_count' => [$activePool->count()],
                'draft_count' => [$draftCount],
                'needs_revision_count' => [$revCount],
            ]);
        }

        $fresh = $activePool->filter(fn (AbilityBankQuestion $q) => ! isset($seenMap[$q->id]))->values();
        $seen = $activePool->filter(fn (AbilityBankQuestion $q) => isset($seenMap[$q->id]))->values();

        if ($fresh->count() >= $requestedCount) {
            return $this->pickDiversified($fresh, $requestedCount, balanceSubjects: $subject === null);
        }

        if (! $allowRepeat) {
            $freshCnt = $fresh->count();
            $seenCnt = $seen->count();

            throw ValidationException::withMessages([
                'allow_repeat' => [
                    "Tersisa {$freshCnt} soal baru yang belum pernah dikerjakan (dari {$activePool->count()} soal aktif; {$seenCnt} sudah pernah dikerjakan). Kurangi jumlah soal atau aktifkan 'Izinkan soal ulang' untuk mengulang soal terlama.",
                ],
                'error_code' => ['fresh_questions_exhausted'],
                'fresh_count' => [$freshCnt],
                'active_count' => [$activePool->count()],
            ]);
        }

        // allow_repeat = true: take ALL fresh questions first, then top up from OLDEST-SEEN questions
        $picked = $fresh->all();
        $remaining = $requestedCount - count($picked);

        // Group seen by timestamp bucket (so ties are randomized) sorted oldest first
        $seenGrouped = $seen->groupBy(fn (AbilityBankQuestion $q) => $seenMap[$q->id] ?? 0)->sortKeys();
        $oldestOrdered = [];
        foreach ($seenGrouped as $bucket) {
            foreach ($this->secureShuffle($bucket->all()) as $q) {
                $oldestOrdered[] = $q;
            }
        }

        $topUp = array_slice($oldestOrdered, 0, $remaining);

        return array_merge($picked, $topUp);
    }

    /**
     * Pick $count questions balancing across subjects (when mixed), topics, and difficulties.
     *
     * @return array<int, AbilityBankQuestion>
     */
    private function pickDiversified(Collection $pool, int $count, bool $balanceSubjects): array
    {
        if ($pool->count() <= $count) {
            return $this->secureShuffle($pool->all());
        }

        if (! $balanceSubjects) {
            return $this->pickAcrossTopicsAndDifficulties($pool, $count);
        }

        // Round-robin shuffled subjects so mixed sessions cover multiple subjects evenly
        $bySubject = [];
        foreach ($pool->groupBy('subject') as $subj => $items) {
            $bySubject[$subj] = $this->orderByTopicAndDifficultyRoundRobin($items);
        }

        $subjectKeys = $this->secureShuffle(array_keys($bySubject));
        $picked = [];
        $cursors = array_fill_keys($subjectKeys, 0);

        while (count($picked) < $count) {
            $progress = false;
            foreach ($subjectKeys as $subj) {
                if (count($picked) >= $count) {
                    break;
                }
                $idx = $cursors[$subj];
                if ($idx < count($bySubject[$subj])) {
                    $picked[] = $bySubject[$subj][$idx];
                    $cursors[$subj] = $idx + 1;
                    $progress = true;
                }
            }
            if (! $progress) {
                break;
            }
        }

        return $picked;
    }

    /**
     * @return array<int, AbilityBankQuestion>
     */
    private function pickAcrossTopicsAndDifficulties(Collection $pool, int $count): array
    {
        $ordered = $this->orderByTopicAndDifficultyRoundRobin($pool);

        return array_slice($ordered, 0, $count);
    }

    /**
     * Round-robin topics (shuffled) and within each topic spread difficulties randomly.
     *
     * @return array<int, AbilityBankQuestion>
     */
    private function orderByTopicAndDifficultyRoundRobin(Collection $items): array
    {
        $byTopic = [];
        foreach ($items->groupBy('topic') as $topic => $topicItems) {
            // Inside each topic, round-robin difficulties so easy/medium/challenging are interleaved
            $byDiff = [];
            foreach ($topicItems->groupBy('difficulty') as $diff => $diffItems) {
                $byDiff[$diff] = $this->secureShuffle($diffItems->all());
            }
            $diffKeys = $this->secureShuffle(array_keys($byDiff));
            $mergedTopic = [];
            $dCur = array_fill_keys($diffKeys, 0);
            while (count($mergedTopic) < $topicItems->count()) {
                foreach ($diffKeys as $dk) {
                    if ($dCur[$dk] < count($byDiff[$dk])) {
                        $mergedTopic[] = $byDiff[$dk][$dCur[$dk]];
                        $dCur[$dk]++;
                    }
                }
            }
            $byTopic[$topic] = $mergedTopic;
        }

        $topicKeys = $this->secureShuffle(array_keys($byTopic));
        $result = [];
        $tCur = array_fill_keys($topicKeys, 0);

        while (count($result) < $items->count()) {
            foreach ($topicKeys as $tk) {
                if ($tCur[$tk] < count($byTopic[$tk])) {
                    $result[] = $byTopic[$tk][$tCur[$tk]];
                    $tCur[$tk]++;
                }
            }
        }

        return $result;
    }

    /**
     * Fisher-Yates shuffle backed by random_int().
     *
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

    private function resolveMasteryLevel(float $percentage): string
    {
        if ($percentage >= self::MASTERED_THRESHOLD) {
            return 'mastered';
        }
        if ($percentage >= self::DEVELOPING_THRESHOLD) {
            return 'developing';
        }

        return 'needs_practice';
    }

    private function resolveMasteryLabel(float $percentage): string
    {
        if ($percentage >= self::MASTERED_THRESHOLD) {
            return 'Sudah Dikuasai Baik';
        }
        if ($percentage >= self::DEVELOPING_THRESHOLD) {
            return 'Sedang Berkembang';
        }

        return 'Perlu Latihan Lanjutan';
    }

    /**
     * @param  array<string, int>  $diffMix
     */
    private function resolveDominantDifficulty(array $diffMix): string
    {
        if (count($diffMix) === 0) {
            return 'Campuran';
        }
        arsort($diffMix);
        $values = array_values($diffMix);
        $keys = array_keys($diffMix);
        if (count($values) >= 2 && $values[0] === $values[1]) {
            return 'Campuran (' . implode(' & ', array_slice($keys, 0, 2)) . ')';
        }

        return (string) $keys[0];
    }

    private function buildSupportiveKidMessage(float $scorePercentage, string $gradeBand): string
    {
        if ($gradeBand === ChildProfile::BAND_1_2) {
            if ($scorePercentage >= 80) {
                return 'Hebat sekali! Kamu sudah menyelesaikan semua soal dengan sangat teliti. Terus semangat belajar ya!';
            }
            if ($scorePercentage >= 60) {
                return 'Bagus sekali! Kamu sudah berusaha sampai selesai. Yuk lihat pembahasannya supaya makin paham!';
            }

            return 'Keren sudah berani mencoba sampai selesai! Membaca pembahasan bersama Ayah/Ibu akan membuatmu semakin hebat.';
        }

        if ($scorePercentage >= 80) {
            return 'Kerja bagus! Kamu sudah memahami sebagian besar materi di sesi ini. Cek pembahasan untuk memperkuat konsepnya.';
        }
        if ($scorePercentage >= 60) {
            return 'Usaha yang sangat baik! Beberapa topik sudah kamu kuasai dan beberapa lainnya bisa makin mantap lewat pembahasan di bawah.';
        }

        return 'Terima kasih sudah menyelesaikan sesi ini dengan tuntas! Setiap latihan adalah langkah belajar—yuk pelajari pembahasannya pelan-pelan.';
    }

    /**
     * @param  array<int, array<string, mixed>>  $bySubject
     * @param  array<int, array<string, mixed>>  $masteredTopics
     * @param  array<int, array<string, mixed>>  $needsPracticeTopics
     */
    private function buildParentCompetencyNarrative(
        string $nickname,
        array $bySubject,
        array $masteredTopics,
        array $needsPracticeTopics
    ): string {
        $parts = [];
        if (count($masteredTopics) > 0) {
            $topNames = array_map(fn ($t) => "{$t['topic']} ({$t['subject']})", array_slice($masteredTopics, 0, 2));
            $parts[] = "{$nickname} menunjukkan pemahaman yang baik pada topik " . implode(' dan ', $topNames) . '.';
        } elseif (count($bySubject) > 0) {
            $parts[] = "{$nickname} sedang membangun fondasi pemahaman pada " . $bySubject[0]['subject'] . '.';
        }

        if (count($needsPracticeTopics) > 0) {
            $needNames = array_map(fn ($t) => "{$t['topic']} ({$t['subject']})", array_slice($needsPracticeTopics, 0, 2));
            $parts[] = 'Topik yang paling bermanfaat untuk didampingi secara santai berikutnya adalah ' . implode(' dan ', $needNames) . '.';
        } else {
            $parts[] = 'Pertahankan ritme latihan singkat dan variatif agar pemahaman tetap terjaga tanpa membebani anak.';
        }

        return implode(' ', $parts);
    }

    /**
     * @param  array<int, array<string, mixed>>  $needsPracticeTopics
     * @param  array<int, array<string, mixed>>  $developingTopics
     * @param  array<int, array<string, mixed>>  $bySubject
     * @return array<int, array<string, mixed>>
     */
    private function buildParentRecommendations(
        string $nickname,
        int $grade,
        array $needsPracticeTopics,
        array $developingTopics,
        array $bySubject,
        Collection $activeBankForGrade
    ): array {
        $recs = [];

        foreach (array_slice($needsPracticeTopics, 0, 3) as $t) {
            $recs[] = [
                'title' => "Ulangi topik {$t['topic']}",
                'subject' => $t['subject'],
                'topic' => $t['topic'],
                'description' => "Saat ini {$nickname} menjawab benar {$t['correct']}/{$t['answered']} ({$t['percentage']}%) pada topik ini. Diskusikan kembali pembahasan soal dengan contoh sehari-hari, lalu coba 5 soal tingkat Mudah atau Menengah.",
            ];
        }

        foreach (array_slice($developingTopics, 0, 2) as $t) {
            if (count($recs) >= 4) {
                break;
            }
            $recs[] = [
                'title' => "Mantapkan {$t['topic']}",
                'subject' => $t['subject'],
                'topic' => $t['topic'],
                'description' => "Pemahaman sudah berkembang ({$t['percentage']}%). Satu sesi latihan ringan lagi pada tingkat kesulitan yang sama akan membantu menguatkan ketelitian {$nickname}.",
            ];
        }

        $practicedSubjects = array_column($bySubject, 'subject');
        $activeSubjects = $activeBankForGrade->pluck('subject')->unique()->values()->all();
        $unpracticed = array_values(array_diff($activeSubjects, $practicedSubjects));

        if (count($unpracticed) > 0 && count($recs) < 5) {
            $nextSubj = $unpracticed[0];
            $recs[] = [
                'title' => "Eksplorasi mata pelajaran {$nextSubj}",
                'subject' => $nextSubj,
                'topic' => null,
                'description' => "{$nickname} belum mencoba soal {$nextSubj} Kelas {$grade} SD. Cobalah 5 soal singkat untuk memetakan kenyamanan awalnya.",
            ];
        }

        if (count($recs) === 0) {
            $recs[] = [
                'title' => 'Tantangan bertahap sesuai kenyamanan anak',
                'subject' => null,
                'topic' => null,
                'description' => "Semua topik yang sudah dikerjakan menunjukkan hasil sangat baik. Bila {$nickname} antusias, ajak mencoba variasi soal baru atau tingkat kesulitan berikutnya secara bertahap.",
            ];
        }

        return $recs;
    }
}
