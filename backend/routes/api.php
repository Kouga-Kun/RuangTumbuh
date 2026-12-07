<?php

use App\Http\Controllers\Api\V1\Admin\AdminCareerController;
use App\Http\Controllers\Api\V1\Admin\AdminDashboardController;
use App\Http\Controllers\Api\V1\Admin\AdminHomeActivityController;
use App\Http\Controllers\Api\V1\Admin\AdminInterestExplorationController;
use App\Http\Controllers\Api\V1\Admin\AdminParentAndChildController;
use App\Http\Controllers\Api\V1\Admin\AdminPersonalityController;
use App\Http\Controllers\Api\V1\Admin\AdminQuestionBankController;
use App\Http\Controllers\Api\V1\Admin\AdminSdContentController;
use App\Http\Controllers\Api\V1\Admin\AdminSdDashboardController;
use App\Http\Controllers\Api\V1\Admin\AdminSettingsController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\Child\ChildInterestExplorationController;
use App\Http\Controllers\Api\V1\Child\ChildModeController;
use App\Http\Controllers\Api\V1\Child\ChildPersonalityController;
use App\Http\Controllers\Api\V1\Child\ChildQuestionBankController;
use App\Http\Controllers\Api\V1\Parent\ChildProfileController;
use App\Http\Controllers\Api\V1\Parent\ParentDashboardController;
use App\Http\Controllers\Api\V1\Parent\ParentInterestExplorationController;
use App\Http\Controllers\Api\V1\Parent\ParentPersonalityController;
use App\Http\Controllers\Api\V1\Parent\ParentQuestionBankController;
use App\Http\Controllers\Api\V1\Parent\ParentSettingsController;
use App\Http\Controllers\Api\V1\ProfileController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    // Public Authentication Endpoints (Rate Limited) — MajorFit SD (Parent & Admin)
    Route::prefix('auth')->middleware('throttle:auth')->group(function () {
        Route::post('/register-parent', [AuthController::class, 'registerParent']);
        Route::post('/login', [AuthController::class, 'login']);
        Route::post('/forgot-password', [AuthController::class, 'forgotPassword']);
        Route::post('/reset-password', [AuthController::class, 'resetPassword']);
    });

    // Authenticated Endpoints (Parent & Admin)
    Route::middleware(['auth:sanctum', 'active', 'throttle:api'])->group(function () {
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::get('/auth/me', [AuthController::class, 'me']);

        // Shared Profile Management
        Route::get('/profile', [ProfileController::class, 'show']);
        Route::put('/profile', [ProfileController::class, 'update']);
        Route::post('/profile/avatar', [ProfileController::class, 'uploadAvatar']);
        Route::put('/profile/password', [ProfileController::class, 'changePassword']);

        // Parent Dashboard & Multi-Child Management (Strict role:parent RBAC)
        Route::prefix('parent')->middleware('role:parent')->group(function () {
            Route::get('/dashboard', [ParentDashboardController::class, 'dashboard']);
            Route::get('/settings', [ParentSettingsController::class, 'show']);
            Route::put('/settings', [ParentSettingsController::class, 'update']);
            Route::put('/pin', [ParentSettingsController::class, 'setPin']);
            Route::post('/verify-pin', [ParentSettingsController::class, 'verifyPin'])->middleware('throttle:pin');

            // Multi-Child Profiles CRUD (Policy + Ownership enforced)
            Route::get('/children', [ChildProfileController::class, 'index']);
            Route::post('/children', [ChildProfileController::class, 'store']);
            Route::get('/children/{child}', [ChildProfileController::class, 'show'])->middleware('child.owner');
            Route::put('/children/{child}', [ChildProfileController::class, 'update'])->middleware('child.owner');
            Route::delete('/children/{child}', [ChildProfileController::class, 'destroy'])->middleware('child.owner');

            // Child Development Insights, Reports & Recommendations for Parents
            Route::get('/children/{child}/summary', [ParentDashboardController::class, 'childSummary'])->middleware('child.owner');
            Route::post('/children/{child}/reports/generate', [ParentDashboardController::class, 'generateReport'])->middleware('child.owner');
            Route::post('/children/{child}/recommendations/refresh', [ParentDashboardController::class, 'refreshRecommendation'])->middleware('child.owner');
            Route::get('/children/{child}/home-activities', [ParentDashboardController::class, 'homeActivities'])->middleware('child.owner');
            Route::post('/children/{child}/home-activities/refresh', [ParentDashboardController::class, 'refreshHomeActivities'])->middleware('child.owner');
            Route::get('/children/{child}/home-activities/{id}', [ParentDashboardController::class, 'homeActivityDetail'])->middleware('child.owner');

            // Parent Guides
            Route::get('/guides', [ParentDashboardController::class, 'guides']);
            Route::get('/guides/{id}', [ParentDashboardController::class, 'guideDetail']);

            // Kenali Kepribadianku (Parent Insights, Separate Observations & Spectrum Education)
            Route::get('/children/{child}/personality', [ParentPersonalityController::class, 'showChildPersonality'])->middleware('child.owner');
            Route::get('/children/{child}/personality/results/{result}', [ParentPersonalityController::class, 'showResultDetail'])->middleware('child.owner');
            Route::post('/children/{child}/personality/observations', [ParentPersonalityController::class, 'storeObservation'])->middleware('child.owner');
            Route::put('/children/{child}/personality/observations/{observation}', [ParentPersonalityController::class, 'updateObservation'])->middleware('child.owner');
            Route::delete('/children/{child}/personality/observations/{observation}', [ParentPersonalityController::class, 'deleteObservation'])->middleware('child.owner');
            Route::get('/personality-education', [ParentPersonalityController::class, 'educationMaterials']);

            // Asah Kemampuanku — Bank Soal 600 Butir (Nilai, Kompetensi & Perkembangan Setara)
            Route::get('/children/{child}/question-bank/progress', [ParentQuestionBankController::class, 'progress'])->middleware('child.owner');
            Route::get('/children/{child}/question-bank/sessions/{session}', [ParentQuestionBankController::class, 'sessionDetail'])->middleware('child.owner');

            // Kenali Minatku (132 Pertanyaan — 11 Bidang Eksplorasi, NULL-safe)
            Route::get('/children/{child}/interest-exploration/summary', [ParentInterestExplorationController::class, 'summary'])->middleware('child.owner');
            Route::get('/children/{child}/interest-exploration/sessions/{session}', [ParentInterestExplorationController::class, 'sessionDetail'])->middleware('child.owner');

            // Jelajahi Cita-citaku (Riwayat Eksplorasi, Favorit & Rekomendasi 200 Profesi)
            Route::get('/children/{child}/career-explorations', [ParentDashboardController::class, 'careerExplorations'])->middleware('child.owner');
        });

        // Child Mode Endpoints (Parent token + strict child.owner verification!)
        Route::prefix('children/{child}')->middleware(['role:parent', 'child.owner'])->group(function () {
            Route::get('/dashboard', [ChildModeController::class, 'dashboard']);
            Route::get('/activities', [ChildModeController::class, 'activities']);
            Route::post('/activities/{activity}/attempts', [ChildModeController::class, 'startAttempt']);
            Route::put('/attempts/{attempt}/answers', [ChildModeController::class, 'saveAnswers']);
            Route::post('/attempts/{attempt}/submit', [ChildModeController::class, 'submitAttempt']);
            Route::get('/careers', [ChildModeController::class, 'careers']);
            Route::get('/careers/recommendations', [ChildModeController::class, 'careerRecommendations']);
            Route::get('/careers/favorites', [ChildModeController::class, 'favoriteCareers']);
            Route::get('/careers/exploration-stats', [ChildModeController::class, 'careerExplorationStats']);
            Route::get('/careers/{career}', [ChildModeController::class, 'careerDetail'])->whereNumber('career');
            Route::post('/careers/{career}/tried-activity', [ChildModeController::class, 'toggleTriedCareerActivity'])->whereNumber('career');
            Route::post('/favorite-careers/{career}', [ChildModeController::class, 'toggleFavoriteCareer'])->whereNumber('career');
            Route::delete('/favorite-careers/{career}', [ChildModeController::class, 'removeFavoriteCareer'])->whereNumber('career');
            Route::get('/achievements', [ChildModeController::class, 'achievements']);
            Route::get('/history', [ChildModeController::class, 'history']);

            // Kenali Minatku — 132 Pertanyaan (4 Sesi x 11 Bidang per Kelompok Kelas)
            Route::prefix('interest-exploration')->group(function () {
                Route::get('/overview', [ChildInterestExplorationController::class, 'overview']);
                Route::get('/sessions', [ChildInterestExplorationController::class, 'history']);
                Route::post('/sessions', [ChildInterestExplorationController::class, 'startSession']);
                Route::get('/sessions/{session}', [ChildInterestExplorationController::class, 'showSession']);
                Route::put('/sessions/{session}/answers', [ChildInterestExplorationController::class, 'saveAnswers']);
                Route::post('/sessions/{session}/submit', [ChildInterestExplorationController::class, 'submitSession']);
                Route::get('/sessions/{session}/result', [ChildInterestExplorationController::class, 'sessionResult']);
                Route::get('/results/latest', [ChildInterestExplorationController::class, 'latestResult']);
            });

            // Kenali Kepribadianku (Bagian dari modul Kenali Diriku)
            Route::prefix('personality')->group(function () {
                Route::get('/overview', [ChildPersonalityController::class, 'overview']);
                Route::get('/questions', [ChildPersonalityController::class, 'questions']);
                Route::post('/sessions', [ChildPersonalityController::class, 'startSession']);
                Route::put('/sessions/{session}/answers', [ChildPersonalityController::class, 'saveAnswers']);
                Route::post('/sessions/{session}/submit', [ChildPersonalityController::class, 'submitSession']);
                Route::get('/results/latest', [ChildPersonalityController::class, 'latestResult']);
                Route::get('/results', [ChildPersonalityController::class, 'history']);
            });

            // Asah Kemampuanku — Bank Soal 600 Butir (Grade-Exact, Randomized, Server-Side Scored)
            Route::prefix('question-bank')->group(function () {
                Route::get('/overview', [ChildQuestionBankController::class, 'overview']);
                Route::get('/sessions', [ChildQuestionBankController::class, 'history']);
                Route::post('/sessions', [ChildQuestionBankController::class, 'startSession']);
                Route::get('/sessions/{session}', [ChildQuestionBankController::class, 'showSession']);
                Route::put('/sessions/{session}/answers', [ChildQuestionBankController::class, 'saveAnswers']);
                Route::post('/sessions/{session}/submit', [ChildQuestionBankController::class, 'submitSession']);
                Route::get('/sessions/{session}/result', [ChildQuestionBankController::class, 'result']);
            });
        });

        // Admin-Exclusive Endpoints (Strict role:admin RBAC — MajorFit SD)
        Route::prefix('admin')->middleware('role:admin')->group(function () {
            // Dashboard, Analytics & Audit Logs
            Route::get('/sd/dashboard', [AdminSdDashboardController::class, 'dashboard']);
            Route::get('/dashboard', [AdminDashboardController::class, 'dashboard']);
            Route::get('/analytics', [AdminDashboardController::class, 'analytics']);
            Route::get('/audit-logs', [AdminDashboardController::class, 'auditLogs']);

            // Manajemen Pengguna (Orang Tua & Profil Anak SD)
            Route::get('/parents', [AdminParentAndChildController::class, 'parents']);
            Route::get('/parents/{id}', [AdminParentAndChildController::class, 'parentDetail']);
            Route::patch('/parents/{id}/status', [AdminParentAndChildController::class, 'updateParentStatus']);
            Route::get('/children', [AdminParentAndChildController::class, 'children']);
            Route::get('/children/{id}', [AdminParentAndChildController::class, 'childDetail']);

            // Kategori Minat & Aktivitas SD
            Route::get('/interest-categories', [AdminSdContentController::class, 'interestCategories']);
            Route::post('/interest-categories', [AdminSdContentController::class, 'storeInterestCategory']);
            Route::put('/interest-categories/{id}', [AdminSdContentController::class, 'updateInterestCategory']);

            Route::get('/sd-activities', [AdminSdContentController::class, 'activities']);
            Route::post('/sd-activities', [AdminSdContentController::class, 'storeActivity']);
            Route::get('/sd-activities/{id}', [AdminSdContentController::class, 'showActivity']);
            Route::put('/sd-activities/{id}', [AdminSdContentController::class, 'updateActivity']);
            Route::post('/sd-activities/{id}/archive', [AdminSdContentController::class, 'archiveActivity']);

            Route::post('/sd-questions', [AdminSdContentController::class, 'storeQuestion']);
            Route::delete('/sd-questions/{id}', [AdminSdContentController::class, 'deleteQuestion']);

            // Eksplorasi Profesi / Cita-Cita Ramah Anak (200 Profesi)
            Route::get('/careers', [AdminCareerController::class, 'index']);
            Route::post('/careers', [AdminCareerController::class, 'store']);
            Route::get('/careers/{id}', [AdminCareerController::class, 'show'])->whereNumber('id');
            Route::put('/careers/{id}', [AdminCareerController::class, 'update'])->whereNumber('id');
            Route::patch('/careers/{id}/status', [AdminCareerController::class, 'updateStatus'])->whereNumber('id');
            Route::delete('/careers/{id}', [AdminCareerController::class, 'destroy'])->whereNumber('id');

            // Panduan Orang Tua & Bank Ide Kegiatan di Rumah (7 Kategori / 42 Template)
            Route::get('/parent-guides', [AdminSdContentController::class, 'guides']);
            Route::post('/parent-guides', [AdminSdContentController::class, 'storeGuide']);
            Route::put('/parent-guides/{id}', [AdminSdContentController::class, 'updateGuide']);
            Route::delete('/parent-guides/{id}', [AdminSdContentController::class, 'deleteGuide']);

            Route::get('/home-activities', [AdminHomeActivityController::class, 'index']);
            Route::post('/home-activities', [AdminHomeActivityController::class, 'store']);
            Route::put('/home-activities/{id}', [AdminHomeActivityController::class, 'update']);
            Route::delete('/home-activities/{id}', [AdminHomeActivityController::class, 'destroy']);

            // Bank Pertanyaan Kenali Minatku (132 Pertanyaan, 11 Bidang)
            Route::prefix('interest-exploration')->group(function () {
                Route::get('/domains', [AdminInterestExplorationController::class, 'domains']);
                Route::get('/questions', [AdminInterestExplorationController::class, 'index']);
                Route::post('/questions', [AdminInterestExplorationController::class, 'store']);
                Route::get('/questions/{id}', [AdminInterestExplorationController::class, 'show'])->whereNumber('id');
                Route::put('/questions/{id}', [AdminInterestExplorationController::class, 'update'])->whereNumber('id');
                Route::delete('/questions/{id}', [AdminInterestExplorationController::class, 'archive'])->whereNumber('id');
            });

            // Bank Pertanyaan & Materi Edukasi Kepribadian
            Route::prefix('personality')->group(function () {
                Route::get('/dimensions', [AdminPersonalityController::class, 'dimensions']);
                Route::get('/questions', [AdminPersonalityController::class, 'questions']);
                Route::post('/questions', [AdminPersonalityController::class, 'storeQuestion']);
                Route::put('/questions/{id}', [AdminPersonalityController::class, 'updateQuestion']);
                Route::delete('/questions/{id}', [AdminPersonalityController::class, 'archiveQuestion']);
                Route::get('/education', [AdminPersonalityController::class, 'educationIndex']);
                Route::post('/education', [AdminPersonalityController::class, 'storeEducation']);
                Route::put('/education/{id}', [AdminPersonalityController::class, 'updateEducation']);
                Route::delete('/education/{id}', [AdminPersonalityController::class, 'archiveEducation']);
            });

            // Bank Soal Asah Kemampuanku (600 Butir SD Kelas 1–6)
            Route::prefix('question-bank')->group(function () {
                Route::get('/', [AdminQuestionBankController::class, 'index']);
                Route::get('/batches', [AdminQuestionBankController::class, 'batches']);
                Route::post('/bulk-status', [AdminQuestionBankController::class, 'bulkStatus']);
                Route::post('/import-csv', [AdminQuestionBankController::class, 'importCsv']);
                Route::post('/', [AdminQuestionBankController::class, 'store']);
                Route::get('/{id}', [AdminQuestionBankController::class, 'show'])->whereNumber('id');
                Route::put('/{id}', [AdminQuestionBankController::class, 'update'])->whereNumber('id');
                Route::delete('/{id}', [AdminQuestionBankController::class, 'destroy'])->whereNumber('id');
            });

            // Pengaturan Sistem & Akun Administrator
            Route::get('/settings', [AdminSettingsController::class, 'index']);
            Route::put('/settings', [AdminSettingsController::class, 'update']);
            Route::post('/admins', [AdminSettingsController::class, 'storeAdmin']);
            Route::patch('/admins/{id}/status', [AdminSettingsController::class, 'updateAdminStatus']);
        });
    });
});
