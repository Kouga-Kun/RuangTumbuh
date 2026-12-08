<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\ForgotPasswordRequest;
use App\Http\Requests\Auth\LoginRequest;
use App\Http\Requests\Auth\ResetPasswordRequest;
use App\Models\ChildProfile;
use App\Models\ParentalConsent;
use App\Models\ParentProfile;
use App\Models\SystemSetting;
use App\Models\User;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class AuthController extends Controller
{
    public function __construct(private readonly AuditLogService $auditLog)
    {
    }

    public function registerParent(Request $request): JsonResponse
    {
        $regSetting = SystemSetting::where('key', 'allow_parent_registration')->first();
        if ($regSetting && (($regSetting->value['enabled'] ?? true) === false)) {
            return response()->json([
                'success' => false,
                'message' => 'Pendaftaran akun orang tua baru sedang ditutup sementara oleh administrator.',
            ], 403);
        }

        $validated = $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:150'],
            'email' => ['required', 'string', 'email', 'max:180', 'unique:users,email'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
            'relationship_type' => ['nullable', Rule::in(['ibu', 'ayah', 'wali', 'orang_tua'])],
            'phone' => ['nullable', 'string', 'max:30'],
            'city' => ['nullable', 'string', 'max:120'],
            'province' => ['nullable', 'string', 'max:120'],
            'parent_pin' => ['nullable', 'digits_between:4,6'],
            'consent_accepted' => ['required', 'accepted'],
            'first_child' => ['nullable', 'array'],
            'first_child.nickname' => ['required_with:first_child', 'string', 'min:2', 'max:60'],
            'first_child.grade_level' => ['required_with:first_child', 'integer', 'min:1', 'max:6'],
            'first_child.school_name' => ['nullable', 'string', 'max:180'],
            'first_child.avatar_code' => ['nullable', Rule::in(['astronaut', 'painter', 'explorer', 'scientist', 'doctor', 'builder', 'reader', 'star'])],
        ]);

        $policyVersion = SystemSetting::where('key', 'parent_consent_policy_version')->value('value')['version'] ?? '1.0';

        $user = DB::transaction(function () use ($validated, $policyVersion, $request): User {
            // Security: Never trust role from frontend; registration always assigns parent role.
            $created = User::create([
                'name' => trim($validated['name']),
                'email' => strtolower(trim($validated['email'])),
                'password' => $validated['password'],
                'role' => User::ROLE_PARENT,
                'status' => User::STATUS_ACTIVE,
                'last_login_at' => now(),
            ]);

            ParentProfile::create([
                'user_id' => $created->id,
                'relationship_type' => $validated['relationship_type'] ?? 'orang_tua',
                'phone' => $validated['phone'] ?? null,
                'city' => $validated['city'] ?? null,
                'province' => $validated['province'] ?? null,
                'parent_pin_hash' => ! empty($validated['parent_pin']) ? Hash::make($validated['parent_pin']) : null,
                'notification_preferences' => [
                    'weekly_summary' => true,
                    'activity_completed' => true,
                    'new_parent_guides' => true,
                ],
                'privacy_preferences' => [
                    'minimize_child_name' => true,
                    'require_pin_to_exit_child_mode' => ! empty($validated['parent_pin']),
                ],
            ]);

            ParentalConsent::create([
                'parent_user_id' => $created->id,
                'child_profile_id' => null,
                'consent_type' => 'account_terms',
                'policy_version' => $policyVersion,
                'accepted_at' => now(),
                'ip_address' => $request->ip(),
                'user_agent' => $request->userAgent(),
            ]);

            if (! empty($validated['first_child'])) {
                $fc = $validated['first_child'];
                $grade = (int) $fc['grade_level'];
                $child = ChildProfile::create([
                    'parent_user_id' => $created->id,
                    'nickname' => trim($fc['nickname']),
                    'grade_level' => $grade,
                    'grade_band' => ChildProfile::resolveGradeBand($grade),
                    'school_name' => $fc['school_name'] ?? null,
                    'avatar_code' => $fc['avatar_code'] ?? 'astronaut',
                    'theme_color' => 'sky',
                    'audio_enabled' => $grade <= 2,
                    'is_active' => true,
                ]);

                ParentalConsent::create([
                    'parent_user_id' => $created->id,
                    'child_profile_id' => $child->id,
                    'consent_type' => 'child_data_processing',
                    'policy_version' => $policyVersion,
                    'accepted_at' => now(),
                    'ip_address' => $request->ip(),
                    'user_agent' => $request->userAgent(),
                ]);
            }

            return $created->load(['parentProfile', 'childProfiles' => fn ($q) => $q->where('is_active', true)->orderBy('id')]);
        });

        $token = $user->createToken('majorfit-web')->plainTextToken;

        return response()->json([
            'success' => true,
            'message' => 'Akun orang tua berhasil dibuat. Selamat datang di RuangTumbuh!',
            'data' => [
                'token' => $token,
                'token_type' => 'Bearer',
                'redirect_path' => '/parent/dashboard',
                'user' => $this->formatUser($user),
            ],
        ], 201);
    }

    public function login(LoginRequest $request): JsonResponse
    {
        $validated = $request->validated();
        $email = strtolower(trim($validated['email']));

        $user = User::where('email', $email)
            ->with(['parentProfile', 'childProfiles' => fn ($q) => $q->where('is_active', true)->orderBy('id')])
            ->first();

        if (! $user || ! Hash::check($validated['password'], $user->password)) {
            return response()->json([
                'success' => false,
                'message' => 'Email atau kata sandi tidak sesuai.',
            ], 401);
        }

        if (! $user->isAdmin() && ! $user->isParent()) {
            return response()->json([
                'success' => false,
                'message' => 'Tipe akun tidak lagi didukung pada RuangTumbuh versi SD. Silakan gunakan akun orang tua/wali atau administrator.',
            ], 403);
        }

        if (! $user->isActive()) {
            return response()->json([
                'success' => false,
                'message' => 'Akun Anda sedang dinonaktifkan. Silakan hubungi administrator RuangTumbuh.',
            ], 403);
        }

        $user->update(['last_login_at' => now()]);
        $token = $user->createToken('majorfit-web')->plainTextToken;

        if ($user->isAdmin()) {
            $this->auditLog->log(
                $user,
                'admin.login',
                'User',
                $user->id,
                "Administrator {$user->name} ({$user->email}) berhasil login ke sistem.",
                null,
                null,
                $request
            );
        }

        return response()->json([
            'success' => true,
            'message' => 'Login berhasil.',
            'data' => [
                'token' => $token,
                'token_type' => 'Bearer',
                'redirect_path' => $this->resolveRedirectPath($user),
                'user' => $this->formatUser($user),
            ],
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $user = $request->user();

        if ($user && $user->isAdmin()) {
            $this->auditLog->log(
                $user,
                'admin.logout',
                'User',
                $user->id,
                "Administrator {$user->name} keluar dari sesi.",
                null,
                null,
                $request
            );
        }

        $user?->currentAccessToken()?->delete();

        return response()->json([
            'success' => true,
            'message' => 'Logout berhasil. Sesi Anda telah diakhiri.',
        ]);
    }

    public function me(Request $request): JsonResponse
    {
        $user = $request->user()->load([
            'parentProfile',
            'childProfiles' => fn ($q) => $q->where('is_active', true)->orderBy('id'),
        ]);

        return response()->json([
            'success' => true,
            'data' => [
                'user' => $this->formatUser($user),
                'redirect_path' => $this->resolveRedirectPath($user),
            ],
        ]);
    }

    public function forgotPassword(ForgotPasswordRequest $request): JsonResponse
    {
        $email = strtolower(trim($request->validated()['email']));
        $user = User::where('email', $email)->first();

        $debugToken = null;
        if ($user) {
            $plainToken = Str::random(40);
            DB::table('password_reset_tokens')->updateOrInsert(
                ['email' => $email],
                [
                    'token' => Hash::make($plainToken),
                    'created_at' => now(),
                ]
            );

            if (app()->environment(['local', 'testing'])) {
                Log::info('MajorFit password reset token generated (local/testing only)', [
                    'email' => $email,
                ]);
                $debugToken = $plainToken;
            }
        }

        $payload = [
            'success' => true,
            'message' => 'Jika email terdaftar di RuangTumbuh, instruksi reset kata sandi telah diproses.',
        ];

        if ($debugToken !== null) {
            $payload['data'] = [
                'dev_reset_token' => $debugToken,
                'note' => 'Token ditampilkan hanya pada environment lokal/pengujian untuk memudahkan verifikasi.',
            ];
        }

        return response()->json($payload);
    }

    public function resetPassword(ResetPasswordRequest $request): JsonResponse
    {
        $validated = $request->validated();
        $email = strtolower(trim($validated['email']));

        $record = DB::table('password_reset_tokens')->where('email', $email)->first();
        if (! $record || ! Hash::check($validated['token'], $record->token)) {
            return response()->json([
                'success' => false,
                'message' => 'Token reset kata sandi tidak valid atau sudah kadaluarsa.',
            ], 422);
        }

        if ($record->created_at && now()->diffInMinutes($record->created_at) > 60) {
            DB::table('password_reset_tokens')->where('email', $email)->delete();

            return response()->json([
                'success' => false,
                'message' => 'Token reset kata sandi telah kadaluarsa. Silakan ajukan permintaan baru.',
            ], 422);
        }

        $user = User::where('email', $email)->first();
        if (! $user) {
            return response()->json([
                'success' => false,
                'message' => 'Pengguna tidak ditemukan.',
            ], 404);
        }

        DB::transaction(function () use ($user, $validated, $email): void {
            $user->update(['password' => $validated['password']]);
            $user->tokens()->delete();
            DB::table('password_reset_tokens')->where('email', $email)->delete();
        });

        return response()->json([
            'success' => true,
            'message' => 'Kata sandi berhasil diperbarui. Silakan login kembali dengan kata sandi baru.',
        ]);
    }

    private function resolveRedirectPath(User $user): string
    {
        if ($user->isAdmin()) {
            return '/admin/dashboard';
        }

        return '/parent/dashboard';
    }

    private function formatUser(User $user): array
    {
        return [
            'id' => $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'role' => $user->role,
            'status' => $user->status,
            'avatar_url' => $user->avatar_url,
            'last_login_at' => $user->last_login_at?->toIso8601String(),
            'created_at' => $user->created_at?->toIso8601String(),
            'parent_profile' => $user->parentProfile ? [
                'relationship_type' => $user->parentProfile->relationship_type,
                'phone' => $user->parentProfile->phone,
                'city' => $user->parentProfile->city,
                'province' => $user->parentProfile->province,
                'has_pin' => $user->parentProfile->has_pin,
                'notification_preferences' => $user->parentProfile->notification_preferences ?? [],
                'privacy_preferences' => $user->parentProfile->privacy_preferences ?? [],
            ] : null,
            'children' => $user->isParent()
                ? $user->childProfiles->map(static fn (ChildProfile $c) => [
                    'id' => $c->id,
                    'nickname' => $c->nickname,
                    'full_name' => $c->full_name,
                    'grade_level' => $c->grade_level,
                    'grade_band' => $c->grade_band,
                    'school_name' => $c->school_name,
                    'avatar_code' => $c->avatar_code,
                    'theme_color' => $c->theme_color,
                    'audio_enabled' => $c->audio_enabled,
                    'total_stars' => $c->total_stars,
                ])->values()
                : [],
        ];
    }
}
