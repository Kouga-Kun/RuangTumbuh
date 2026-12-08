<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class UserSeeder extends Seeder
{
    public function run(): void
    {
        $isLocalOrTesting = app()->environment(['local', 'testing']);
        $adminEmail = env('ADMIN_SEED_EMAIL', $isLocalOrTesting ? 'admin@majorfit.id' : null);
        $adminPassword = env('ADMIN_SEED_PASSWORD', $isLocalOrTesting ? 'AdminMajorFit123!' : null);

        if ($adminEmail && $adminPassword) {
            User::updateOrCreate(
                ['email' => $adminEmail],
                [
                    'name' => 'Administrator RuangTumbuh',
                    'password' => Hash::make($adminPassword),
                    'role' => User::ROLE_ADMIN,
                    'status' => User::STATUS_ACTIVE,
                    'email_verified_at' => now(),
                ]
            );
        }
    }
}
