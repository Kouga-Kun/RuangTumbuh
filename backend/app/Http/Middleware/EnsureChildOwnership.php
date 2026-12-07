<?php

namespace App\Http\Middleware;

use App\Models\ChildProfile;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsureChildOwnership
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();
        if (! $user) {
            return response()->json([
                'success' => false,
                'message' => 'Autentikasi diperlukan.',
            ], 401);
        }

        $childParam = $request->route('child');
        $child = $childParam instanceof ChildProfile
            ? $childParam
            : ChildProfile::find($childParam);

        if (! $child) {
            return response()->json([
                'success' => false,
                'message' => 'Profil anak tidak ditemukan.',
            ], 404);
        }

        if (! $user->isParent() || (int) $child->parent_user_id !== (int) $user->id) {
            return response()->json([
                'success' => false,
                'message' => 'Akses ditolak. Profil anak ini tidak terhubung dengan akun orang tua Anda.',
            ], 403);
        }

        $request->attributes->set('verified_child', $child);

        return $next($request);
    }
}
