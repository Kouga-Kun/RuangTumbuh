<?php

namespace Database\Seeders;

use App\Models\ChildProfile;
use App\Models\ParentalConsent;
use App\Models\ParentProfile;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class SampleFamilySeeder extends Seeder
{
    public function run(): void
    {
        if (! app()->environment(['local', 'testing'])) {
            return;
        }

        // Family 1: Ibu Nadia (3 children spanning all 3 SD grade bands: 1-2, 3-4, 5-6)
        $nadia = User::updateOrCreate(
            ['email' => 'ibu.nadia@parent.majorfit.id'],
            [
                'name' => 'Nadia Kusuma',
                'password' => Hash::make('ParentMajorFit123!'),
                'role' => User::ROLE_PARENT,
                'status' => User::STATUS_ACTIVE,
                'email_verified_at' => now(),
            ]
        );

        ParentProfile::updateOrCreate(
            ['user_id' => $nadia->id],
            [
                'relationship_type' => 'ibu',
                'phone' => '081234500111',
                'city' => 'Bandung',
                'province' => 'Jawa Barat',
                'parent_pin_hash' => Hash::make('1234'),
                'notification_preferences' => [
                    'weekly_summary' => true,
                    'activity_completed' => true,
                    'new_parent_guides' => true,
                ],
                'privacy_preferences' => [
                    'minimize_child_name' => true,
                    'require_pin_to_exit_child_mode' => true,
                ],
            ]
        );

        ParentalConsent::firstOrCreate(
            ['parent_user_id' => $nadia->id, 'child_profile_id' => null, 'consent_type' => 'account_terms'],
            ['policy_version' => '1.0', 'accepted_at' => now()]
        );

        $nadiaChildren = [
            ['nickname' => 'Rafi', 'full_name' => 'Rafi Pratama', 'grade_level' => 2, 'school_name' => 'SD Negeri 01 Bandung', 'avatar_code' => 'astronaut', 'theme_color' => 'sky', 'audio_enabled' => true],
            ['nickname' => 'Alya', 'full_name' => 'Alya Kusuma', 'grade_level' => 4, 'school_name' => 'SD Negeri 01 Bandung', 'avatar_code' => 'painter', 'theme_color' => 'violet', 'audio_enabled' => true],
            ['nickname' => 'Dafa', 'full_name' => 'Dafa Ramadhan', 'grade_level' => 6, 'school_name' => 'SD Negeri 01 Bandung', 'avatar_code' => 'explorer', 'theme_color' => 'teal', 'audio_enabled' => false],
        ];

        foreach ($nadiaChildren as $c) {
            $child = ChildProfile::updateOrCreate(
                ['parent_user_id' => $nadia->id, 'nickname' => $c['nickname']],
                array_merge($c, [
                    'grade_band' => ChildProfile::resolveGradeBand($c['grade_level']),
                    'is_active' => true,
                ])
            );
            ParentalConsent::firstOrCreate(
                ['parent_user_id' => $nadia->id, 'child_profile_id' => $child->id, 'consent_type' => 'child_data_processing'],
                ['policy_version' => '1.0', 'accepted_at' => now()]
            );
        }

        // Family 2: Ayah Rendi (for cross-parent isolation verification & demo)
        $rendi = User::updateOrCreate(
            ['email' => 'ayah.rendi@parent.majorfit.id'],
            [
                'name' => 'Rendi Saputra',
                'password' => Hash::make('ParentMajorFit123!'),
                'role' => User::ROLE_PARENT,
                'status' => User::STATUS_ACTIVE,
                'email_verified_at' => now(),
            ]
        );

        ParentProfile::updateOrCreate(
            ['user_id' => $rendi->id],
            [
                'relationship_type' => 'ayah',
                'phone' => '081398700222',
                'city' => 'Yogyakarta',
                'province' => 'DI Yogyakarta',
                'parent_pin_hash' => Hash::make('5678'),
                'notification_preferences' => ['weekly_summary' => true, 'activity_completed' => true],
                'privacy_preferences' => ['minimize_child_name' => true, 'require_pin_to_exit_child_mode' => true],
            ]
        );

        ParentalConsent::firstOrCreate(
            ['parent_user_id' => $rendi->id, 'child_profile_id' => null, 'consent_type' => 'account_terms'],
            ['policy_version' => '1.0', 'accepted_at' => now()]
        );

        $kira = ChildProfile::updateOrCreate(
            ['parent_user_id' => $rendi->id, 'nickname' => 'Kira'],
            [
                'full_name' => 'Kira Saputra',
                'grade_level' => 3,
                'grade_band' => ChildProfile::resolveGradeBand(3),
                'school_name' => 'SD Negeri 05 Yogyakarta',
                'avatar_code' => 'scientist',
                'theme_color' => 'amber',
                'audio_enabled' => true,
                'is_active' => true,
            ]
        );

        ParentalConsent::firstOrCreate(
            ['parent_user_id' => $rendi->id, 'child_profile_id' => $kira->id, 'consent_type' => 'child_data_processing'],
            ['policy_version' => '1.0', 'accepted_at' => now()]
        );
    }
}
