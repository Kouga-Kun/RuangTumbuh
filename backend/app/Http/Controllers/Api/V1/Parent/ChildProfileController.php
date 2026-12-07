<?php

namespace App\Http\Controllers\Api\V1\Parent;

use App\Http\Controllers\Controller;
use App\Models\ChildProfile;
use App\Models\ParentalConsent;
use App\Models\SystemSetting;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\Rule;

class ChildProfileController extends Controller
{
    private const ALLOWED_AVATARS = [
        'astronaut', 'painter', 'explorer', 'scientist', 'doctor', 'builder', 'reader', 'star',
    ];

    private const ALLOWED_THEMES = [
        'sky', 'galaxy', 'ocean', 'forest', 'sunset', 'rose',
        // Legacy theme codes preserved for full backwards compatibility
        'violet', 'teal', 'amber', 'emerald',
    ];

    public function index(Request $request): JsonResponse
    {
        $children = ChildProfile::where('parent_user_id', $request->user()->id)
            ->where('is_active', true)
            ->withCount(['activityResults', 'achievements', 'favoriteCareers'])
            ->orderBy('id')
            ->get();

        return response()->json([
            'success' => true,
            'data' => $children,
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $user = $request->user();
        $existingCount = ChildProfile::where('parent_user_id', $user->id)->where('is_active', true)->count();
        if ($existingCount >= 8) {
            return response()->json([
                'success' => false,
                'message' => 'Batas maksimal 8 profil anak aktif per akun orang tua telah tercapai.',
            ], 422);
        }

        $validated = $request->validate([
            'nickname' => ['required', 'string', 'min:2', 'max:60'],
            'full_name' => ['nullable', 'string', 'max:120'],
            'birth_date' => ['nullable', 'date', 'before:today'],
            'grade_level' => ['required', 'integer', 'min:1', 'max:6'],
            'school_name' => ['nullable', 'string', 'max:180'],
            'avatar_code' => ['nullable', Rule::in(self::ALLOWED_AVATARS)],
            'theme_color' => ['nullable', Rule::in(self::ALLOWED_THEMES)],
            'audio_enabled' => ['nullable', 'boolean'],
            'consent_accepted' => ['required', 'accepted'],
        ]);

        $policyVersion = SystemSetting::where('key', 'parent_consent_policy_version')->value('value')['version'] ?? '1.0';
        $grade = (int) $validated['grade_level'];

        $child = DB::transaction(function () use ($user, $validated, $grade, $policyVersion, $request): ChildProfile {
            // Security: parent_user_id ALWAYS comes from authenticated user, never from request body.
            $created = ChildProfile::create([
                'parent_user_id' => $user->id,
                'nickname' => trim($validated['nickname']),
                'full_name' => ! empty($validated['full_name']) ? trim($validated['full_name']) : null,
                'birth_date' => $validated['birth_date'] ?? null,
                'grade_level' => $grade,
                'grade_band' => ChildProfile::resolveGradeBand($grade),
                'school_name' => ! empty($validated['school_name']) ? trim($validated['school_name']) : null,
                'avatar_code' => $validated['avatar_code'] ?? 'astronaut',
                'theme_color' => $validated['theme_color'] ?? 'sky',
                'audio_enabled' => $validated['audio_enabled'] ?? ($grade <= 2),
                'is_active' => true,
            ]);

            ParentalConsent::create([
                'parent_user_id' => $user->id,
                'child_profile_id' => $created->id,
                'consent_type' => 'child_data_processing',
                'policy_version' => $policyVersion,
                'accepted_at' => now(),
                'ip_address' => $request->ip(),
                'user_agent' => $request->userAgent(),
            ]);

            return $created;
        });

        return response()->json([
            'success' => true,
            'message' => "Profil anak {$child->nickname} berhasil ditambahkan.",
            'data' => $child,
        ], 201);
    }

    public function show(ChildProfile $child): JsonResponse
    {
        Gate::authorize('view', $child);

        $child->loadCount(['activityResults', 'achievements', 'favoriteCareers']);

        return response()->json([
            'success' => true,
            'data' => $child,
        ]);
    }

    public function update(Request $request, ChildProfile $child): JsonResponse
    {
        Gate::authorize('update', $child);

        $validated = $request->validate([
            'nickname' => ['sometimes', 'required', 'string', 'min:2', 'max:60'],
            'full_name' => ['nullable', 'string', 'max:120'],
            'birth_date' => ['nullable', 'date', 'before:today'],
            'grade_level' => ['sometimes', 'required', 'integer', 'min:1', 'max:6'],
            'school_name' => ['nullable', 'string', 'max:180'],
            'avatar_code' => ['sometimes', Rule::in(self::ALLOWED_AVATARS)],
            'theme_color' => ['sometimes', Rule::in(self::ALLOWED_THEMES)],
            'audio_enabled' => ['sometimes', 'boolean'],
        ]);

        if (isset($validated['grade_level'])) {
            $validated['grade_band'] = ChildProfile::resolveGradeBand((int) $validated['grade_level']);
        }

        $child->update($validated);

        return response()->json([
            'success' => true,
            'message' => "Profil {$child->nickname} berhasil diperbarui.",
            'data' => $child->fresh(),
        ]);
    }

    public function destroy(ChildProfile $child): JsonResponse
    {
        Gate::authorize('delete', $child);

        $child->update(['is_active' => false]);
        $child->delete();

        return response()->json([
            'success' => true,
            'message' => "Profil anak {$child->nickname} berhasil diarsipkan.",
        ]);
    }
}
