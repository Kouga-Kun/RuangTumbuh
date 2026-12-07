<?php

namespace App\Policies;

use App\Models\ChildProfile;
use App\Models\User;

class ChildProfilePolicy
{
    public function view(User $user, ChildProfile $child): bool
    {
        return ($user->isParent() && $user->id === $child->parent_user_id) || $user->isAdmin();
    }

    public function update(User $user, ChildProfile $child): bool
    {
        return $user->isParent() && $user->id === $child->parent_user_id;
    }

    public function delete(User $user, ChildProfile $child): bool
    {
        return $user->isParent() && $user->id === $child->parent_user_id;
    }

    public function accessChildMode(User $user, ChildProfile $child): bool
    {
        return $user->isParent() && $user->id === $child->parent_user_id && $child->is_active;
    }
}
