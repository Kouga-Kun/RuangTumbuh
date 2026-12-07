<?php

namespace App\Policies;

use App\Models\ChildActivityAttempt;
use App\Models\User;

class ChildActivityAttemptPolicy
{
    public function view(User $user, ChildActivityAttempt $attempt): bool
    {
        if ($user->isAdmin()) {
            return true;
        }

        return $user->isParent() && $attempt->child?->parent_user_id === $user->id;
    }

    public function update(User $user, ChildActivityAttempt $attempt): bool
    {
        return $user->isParent() && $attempt->child?->parent_user_id === $user->id;
    }
}
