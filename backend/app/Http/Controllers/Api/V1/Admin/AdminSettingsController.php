<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\SystemSetting;
use App\Models\User;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class AdminSettingsController extends Controller
{
    public function __construct(private readonly AuditLogService $auditLog)
    {
    }

    public function index(): JsonResponse
    {
        $settings = SystemSetting::orderBy('group')->orderBy('key')->get();
        $admins = User::where('role', User::ROLE_ADMIN)
            ->orderBy('created_at')
            ->get(['id', 'name', 'email', 'role', 'status', 'last_login_at', 'created_at']);

        return response()->json([
            'success' => true,
            'data' => [
                'settings' => $settings,
                'admins' => $admins,
            ],
        ]);
    }

    private const ALLOWED_SETTING_KEYS = [
        'platform_name',
        'support_email',
        'allow_parent_registration',
        'require_parent_pin_for_exit',
        'parent_consent_policy_version',
        'recommendation_disclaimer',
    ];

    public function update(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'settings' => ['required', 'array', 'min:1'],
            'settings.*.key' => ['required', 'string', 'max:100', Rule::in(self::ALLOWED_SETTING_KEYS)],
            'settings.*.value' => ['required', 'array'],
        ]);

        $changes = [];
        foreach ($validated['settings'] as $item) {
            $existing = SystemSetting::where('key', $item['key'])->first();
            $oldVal = $existing?->value;
            SystemSetting::updateOrCreate(
                ['key' => $item['key']],
                [
                    'value' => $item['value'],
                    'updated_by' => $request->user()->id,
                ]
            );
            $changes[$item['key']] = ['old' => $oldVal, 'new' => $item['value']];
        }

        $this->auditLog->log(
            $request->user(),
            'settings.updated',
            'SystemSetting',
            null,
            'Memperbarui pengaturan sistem RuangTumbuh ('.implode(', ', array_keys($changes)).').',
            null,
            $changes,
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Pengaturan sistem berhasil disimpan.',
            'data' => SystemSetting::orderBy('group')->orderBy('key')->get(),
        ]);
    }

    public function storeAdmin(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:150'],
            'email' => ['required', 'email', 'max:180', 'unique:users,email'],
            'password' => ['required', 'string', 'min:8'],
        ]);

        $admin = User::create([
            'name' => $validated['name'],
            'email' => strtolower(trim($validated['email'])),
            'password' => $validated['password'],
            'role' => User::ROLE_ADMIN,
            'status' => User::STATUS_ACTIVE,
            'email_verified_at' => now(),
        ]);

        $this->auditLog->log(
            $request->user(),
            'admin.created',
            'User',
            $admin->id,
            "Menambahkan akun administrator baru: {$admin->name} ({$admin->email}).",
            null,
            ['name' => $admin->name, 'email' => $admin->email, 'role' => $admin->role],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Akun administrator berhasil dibuat.',
            'data' => $admin->only(['id', 'name', 'email', 'role', 'status', 'created_at']),
        ], 201);
    }

    public function updateAdminStatus(Request $request, int $id): JsonResponse
    {
        if ($request->user()->id === $id) {
            return response()->json([
                'success' => false,
                'message' => 'Anda tidak dapat menonaktifkan akun administrator Anda sendiri.',
            ], 422);
        }

        $admin = User::where('role', User::ROLE_ADMIN)->findOrFail($id);

        $validated = $request->validate([
            'status' => ['required', Rule::in([User::STATUS_ACTIVE, User::STATUS_SUSPENDED])],
        ]);

        $oldStatus = $admin->status;
        $admin->update(['status' => $validated['status']]);

        if ($validated['status'] === User::STATUS_SUSPENDED) {
            $admin->tokens()->delete();
        }

        $this->auditLog->log(
            $request->user(),
            'admin.status_updated',
            'User',
            $admin->id,
            "Mengubah status akun administrator {$admin->name} dari {$oldStatus} menjadi {$validated['status']}.",
            ['status' => $oldStatus],
            ['status' => $validated['status']],
            $request
        );

        return response()->json([
            'success' => true,
            'message' => 'Status akun administrator berhasil diperbarui.',
            'data' => $admin->only(['id', 'name', 'email', 'role', 'status']),
        ]);
    }
}
