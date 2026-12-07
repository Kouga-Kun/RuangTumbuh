<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * 24 tabel legacy SMA/SMK (kelas 10-12) dalam urutan child-before-parent FK.
     *
     * Backup penuh pre-cleanup tersedia di:
     * majorfit_pre_cleanup_20261207.sql (SHA-256: FA96A1B591CE3541A6EC312246EF9A01F58C21B32DDA9DE0AD701A878B3D9900)
     */
    private const LEGACY_TABLES = [
        'career_plan_tasks',
        'career_plans',
        'saved_careers',
        'saved_majors',
        'saved_scholarships',
        'scholarship_majors',
        'scholarships',
        'recommendation_items',
        'recommendation_runs',
        'recommendation_configs',
        'assessment_result_details',
        'assessment_results',
        'assessment_answers',
        'assessment_attempts',
        'assessment_options',
        'assessment_questions',
        'assessment_domains',
        'assessments',
        'major_career',
        'major_domain_profiles',
        'study_programs',
        'universities',
        'majors',
        'student_profiles',
    ];

    private const LEGACY_SETTING_KEYS = [
        'allow_student_registration',
        'academic_test_default_duration',
        'enable_legacy_sma_modules',
    ];

    public function up(): void
    {
        // 1. Drop 24 tabel legacy SMA/SMK secara berurutan (child-first) tanpa menyentuh 52 tabel aktif MajorFit SD.
        foreach (self::LEGACY_TABLES as $table) {
            Schema::dropIfExists($table);
        }

        // 2. Hapus token Sanctum & akun legacy dengan role = 'student' (lindungi penuh akun admin & parent).
        if (Schema::hasTable('users')) {
            $studentIds = DB::table('users')
                ->where('role', 'student')
                ->pluck('id')
                ->all();

            if ($studentIds !== [] && Schema::hasTable('personal_access_tokens')) {
                DB::table('personal_access_tokens')
                    ->where('tokenable_type', 'App\\Models\\User')
                    ->whereIn('tokenable_id', $studentIds)
                    ->delete();
            }

            if ($studentIds !== []) {
                DB::table('users')
                    ->where('role', 'student')
                    ->whereIn('id', $studentIds)
                    ->delete();
            }

            // 3. Ubah default kolom users.role dari 'student' ke 'parent' pada MySQL/MariaDB.
            if (in_array(DB::getDriverName(), ['mysql', 'mariadb'], true)) {
                DB::statement("ALTER TABLE `users` MODIFY `role` VARCHAR(20) NOT NULL DEFAULT 'parent'");
            }
        }

        // 4. Hapus 3 key legacy pada system_settings (pertahankan 6 key aktif MajorFit SD).
        if (Schema::hasTable('system_settings')) {
            DB::table('system_settings')
                ->whereIn('key', self::LEGACY_SETTING_KEYS)
                ->delete();

            // Perbarui teks disclaimer jika masih menyebut istilah legacy SMA/SMK/jurusan/kelulusan.
            $disclaimer = DB::table('system_settings')->where('key', 'recommendation_disclaimer')->first();
            if ($disclaimer && preg_match('/jurusan|SMA|SMK|kampus|perguruan tinggi|Compatibility Index|Indeks Kecocokan|kelulusan/i', (string) $disclaimer->value)) {
                DB::table('system_settings')
                    ->where('key', 'recommendation_disclaimer')
                    ->update([
                        'value' => json_encode([
                            'text' => 'Hasil eksplorasi minat, kemampuan, kepribadian, dan rekomendasi kegiatan di MajorFit bersifat edukatif dan suportif untuk membantu orang tua mendampingi perkembangan anak SD kelas 1–6, bukan merupakan diagnosis klinis ataupun penentuan akhir masa depan anak.',
                        ], JSON_UNESCAPED_UNICODE),
                        'description' => 'Disclaimer edukatif pada hasil eksplorasi dan rekomendasi MajorFit SD',
                        'updated_at' => now(),
                    ]);
            }
        }
    }

    public function down(): void
    {
        // Catatan pemulihan: tabel dan data legacy SMA/SMK yang telah dihapus hanya dipulihkan
        // dari backup penuh MySQL `majorfit_pre_cleanup_20261207.sql` agar integritas data terjaga.
        if (Schema::hasTable('users') && in_array(DB::getDriverName(), ['mysql', 'mariadb'], true)) {
            DB::statement("ALTER TABLE `users` MODIFY `role` VARCHAR(20) NOT NULL DEFAULT 'student'");
        }
    }
};
