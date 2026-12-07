<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $seeders = [
            UserSeeder::class,
            SdPlatformSeeder::class,
            InterestExploration132Seeder::class,
            SdCareersCatalogSeeder::class,
            HomeActivityBankSeeder::class,
            PersonalityExplorationSeeder::class,
            PersonalityEducationSeeder::class,
        ];

        // Akun keluarga demo hanya di-seed pada environment local/testing
        if (app()->environment(['local', 'testing'])) {
            $seeders[] = SampleFamilySeeder::class;
        }

        $this->call($seeders);
    }
}
