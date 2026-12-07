<?php

namespace App\Http\Controllers\Api\V1\Parent;

use App\Http\Controllers\Controller;
use App\Models\ParentalConsent;
use App\Models\ParentProfile;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;

class ParentSettingsController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        $user = $request->user()->load('parentProfile');
        $consents = ParentalConsent::where('parent_user_id', $user->id)
            ->with('child:id,nickname,grade_level')
            ->latest('accepted_at')
            ->get();

        return response()->json([
            'success' => true,
            'data' => [
                'user' => [
                    'id' => $user->id,
                    'name' => $user->name,
                    'email' => $user->email,
                    'role' => $user->role,
                    'created_at' => $user->created_at?->toIso8601String(),
                ],
                'parent_profile' => $user->parentProfile,
                'consents' => $consents,
            ],
        ]);
    }

    public function update(Request $request): JsonResponse
    {
        $user = $request->user();
        $validated = $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:150'],
            'relationship_type' => ['nullable', Rule::in(['ibu', 'ayah', 'wali', 'orang_tua'])],
            'phone' => ['nullable', 'string', 'max:30'],
            'city' => ['nullable', 'string', 'max:120'],
            'province' => ['nullable', 'string', 'max:120'],
            'notification_preferences' => ['nullable', 'array'],
            'notification_preferences.weekly_summary' => ['sometimes', 'boolean'],
            'notification_preferences.activity_completed' => ['sometimes', 'boolean'],
            'notification_preferences.new_parent_guides' => ['sometimes', 'boolean'],
            'privacy_preferences' => ['nullable', 'array'],
            'privacy_preferences.minimize_child_name' => ['sometimes', 'boolean'],
            'privacy_preferences.require_pin_to_exit_child_mode' => ['sometimes', 'boolean'],
        ]);

        $user->update(['name' => trim($validated['name'])]);

        $allowedNotif = isset($validated['notification_preferences'])
            ? array_intersect_key($validated['notification_preferences'], array_flip(['weekly_summary', 'activity_completed', 'new_parent_guides']))
            : null;
        $allowedPrivacy = isset($validated['privacy_preferences'])
            ? array_intersect_key($validated['privacy_preferences'], array_flip(['minimize_child_name', 'require_pin_to_exit_child_mode']))
            : null;

        $profile = ParentProfile::updateOrCreate(
            ['user_id' => $user->id],
            [
                'relationship_type' => $validated['relationship_type'] ?? ($user->parentProfile?->relationship_type ?? 'orang_tua'),
                'phone' => $validated['phone'] ?? null,
                'city' => $validated['city'] ?? null,
                'province' => $validated['province'] ?? null,
                'notification_preferences' => $allowedNotif !== null
                    ? array_merge($user->parentProfile?->notification_preferences ?? [], $allowedNotif)
                    : ($user->parentProfile?->notification_preferences ?? []),
                'privacy_preferences' => $allowedPrivacy !== null
                    ? array_merge($user->parentProfile?->privacy_preferences ?? [], $allowedPrivacy)
                    : ($user->parentProfile?->privacy_preferences ?? []),
            ]
        );

        return response()->json([
            'success' => true,
            'message' => 'Pengaturan akun dan privasi orang tua berhasil disimpan.',
            'data' => [
                'name' => $user->fresh()->name,
                'parent_profile' => $profile->fresh(),
            ],
        ]);
    }

    public function setPin(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'pin' => ['required', 'digits_between:4,6', 'confirmed'],
            'current_password' => ['required', 'string'],
        ]);

        $user = $request->user();
        if (! Hash::check($validated['current_password'], $user->password)) {
            return response()->json([
                'success' => false,
                'message' => 'Kata sandi akun tidak sesuai.',
                'errors' => ['current_password' => ['Kata sandi akun tidak sesuai.']],
            ], 422);
        }

        $profile = ParentProfile::firstOrCreate(['user_id' => $user->id]);
        $privacy = $profile->privacy_preferences ?? [];
        $privacy['require_pin_to_exit_child_mode'] = true;

        $profile->update([
            'parent_pin_hash' => Hash::make($validated['pin']),
            'privacy_preferences' => $privacy,
        ]);

        return response()->json([
            'success' => true,
            'message' => 'PIN Orang Tua berhasil diperbarui untuk melindungi akses keluar Child Mode.',
            'data' => ['has_pin' => true],
        ]);
    }

    public function verifyPin(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'pin' => ['required', 'string', 'min:4', 'max:64'],
        ]);

        $user = $request->user()->load('parentProfile');
        $pinHash = $user->parentProfile?->parent_pin_hash;

        // If parent has a PIN set, verify against PIN; otherwise verify against account password.
        $valid = $pinHash
            ? Hash::check($validated['pin'], $pinHash)
            : Hash::check($validated['pin'], $user->password);

        if (! $valid) {
            return response()->json([
                'success' => false,
                'message' => $pinHash
                    ? 'PIN Orang Tua tidak sesuai.'
                    : 'Kata sandi akun orang tua tidak sesuai.',
            ], 422);
        }

        return response()->json([
            'success' => true,
            'message' => 'Verifikasi orang tua berhasil.',
        ]);
    }
}
