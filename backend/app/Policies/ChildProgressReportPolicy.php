<?php

namespace App\Policies;

use App\Models\ChildProgressReport;
use App\Models\User;

class ChildProgressReportPolicy
{
    public function view(User $user, ChildProgressReport $report): bool
    {
        if ($user->isAdmin()) {
            return true;
        }

        return $user->isParent() && $report->child?->parent_user_id === $user->id;
    }
}
