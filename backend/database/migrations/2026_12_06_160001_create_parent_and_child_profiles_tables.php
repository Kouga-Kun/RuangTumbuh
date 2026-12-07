<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('parent_profiles', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained()->cascadeOnDelete();
            $table->string('relationship_type', 30)->default('orang_tua'); // ibu | ayah | wali | orang_tua
            $table->string('phone', 30)->nullable();
            $table->string('city', 120)->nullable();
            $table->string('province', 120)->nullable();
            $table->string('parent_pin_hash')->nullable();
            $table->json('notification_preferences')->nullable();
            $table->json('privacy_preferences')->nullable();
            $table->timestamps();
        });

        Schema::create('child_profiles', function (Blueprint $table) {
            $table->id();
            $table->foreignId('parent_user_id')->constrained('users')->cascadeOnDelete();
            $table->string('nickname', 60);
            $table->string('full_name', 120)->nullable();
            $table->date('birth_date')->nullable();
            $table->unsignedTinyInteger('grade_level')->default(1)->index(); // 1..6 SD
            $table->string('grade_band', 10)->default('1-2')->index(); // 1-2 | 3-4 | 5-6
            $table->string('school_name', 180)->nullable();
            $table->string('avatar_code', 40)->default('astronaut');
            $table->string('theme_color', 20)->default('sky');
            $table->boolean('audio_enabled')->default(true);
            $table->unsignedInteger('total_stars')->default(0);
            $table->boolean('is_active')->default(true)->index();
            $table->timestamps();
            $table->softDeletes();

            $table->index(['parent_user_id', 'is_active']);
        });

        Schema::create('parental_consents', function (Blueprint $table) {
            $table->id();
            $table->foreignId('parent_user_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('child_profile_id')->nullable()->constrained('child_profiles')->cascadeOnDelete();
            $table->string('consent_type', 60)->index(); // account_terms | child_data_processing
            $table->string('policy_version', 30)->default('1.0');
            $table->timestamp('accepted_at');
            $table->string('ip_address', 45)->nullable();
            $table->text('user_agent')->nullable();
            $table->timestamp('revoked_at')->nullable();
            $table->timestamps();

            $table->index(['parent_user_id', 'consent_type']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('parental_consents');
        Schema::dropIfExists('child_profiles');
        Schema::dropIfExists('parent_profiles');
    }
};
