<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('achievements', function (Blueprint $table) {
            $table->id();
            $table->string('code', 60)->unique();
            $table->string('title', 120);
            $table->text('description');
            $table->string('icon_key', 50)->default('trophy');
            $table->string('color_hex', 20)->default('#F59E0B');
            $table->string('criteria_type', 40); // activities_completed | interest_done | ability_done | careers_favorited | stars_total
            $table->unsignedInteger('criteria_threshold')->default(1);
            $table->unsignedSmallInteger('stars_bonus')->default(5);
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        Schema::create('child_achievements', function (Blueprint $table) {
            $table->id();
            $table->foreignId('child_profile_id')->constrained('child_profiles')->cascadeOnDelete();
            $table->foreignId('achievement_id')->constrained('achievements')->cascadeOnDelete();
            $table->timestamp('unlocked_at');
            $table->timestamps();

            $table->unique(['child_profile_id', 'achievement_id']);
        });

        Schema::create('child_favorite_careers', function (Blueprint $table) {
            $table->id();
            $table->foreignId('child_profile_id')->constrained('child_profiles')->cascadeOnDelete();
            $table->foreignId('career_id')->constrained('careers')->cascadeOnDelete();
            $table->timestamps();

            $table->unique(['child_profile_id', 'career_id']);
        });

        Schema::create('child_activity_logs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('child_profile_id')->constrained('child_profiles')->cascadeOnDelete();
            $table->string('event_type', 50)->index();
            $table->string('title', 180);
            $table->string('subtitle', 255)->nullable();
            $table->json('metadata')->nullable();
            $table->timestamp('occurred_at')->index();
            $table->timestamps();

            $table->index(['child_profile_id', 'occurred_at']);
        });

        Schema::create('parent_recommendations', function (Blueprint $table) {
            $table->id();
            $table->foreignId('child_profile_id')->constrained('child_profiles')->cascadeOnDelete();
            $table->foreignId('source_interest_result_id')->nullable()->constrained('child_activity_results')->nullOnDelete();
            $table->foreignId('source_ability_result_id')->nullable()->constrained('child_activity_results')->nullOnDelete();
            $table->string('grade_band_snapshot', 10);
            $table->text('summary');
            $table->json('home_activities')->nullable();
            $table->json('learning_tips')->nullable();
            $table->json('suggested_careers')->nullable();
            $table->timestamp('generated_at');
            $table->timestamps();

            $table->index(['child_profile_id', 'generated_at']);
        });

        Schema::create('child_progress_reports', function (Blueprint $table) {
            $table->id();
            $table->foreignId('child_profile_id')->constrained('child_profiles')->cascadeOnDelete();
            $table->string('period_label', 80);
            $table->date('period_start');
            $table->date('period_end');
            $table->unsignedTinyInteger('grade_level_snapshot');
            $table->unsignedInteger('activities_completed')->default(0);
            $table->unsignedInteger('stars_earned')->default(0);
            $table->json('interest_snapshot')->nullable();
            $table->json('ability_snapshot')->nullable();
            $table->text('growth_notes');
            $table->json('parent_action_items')->nullable();
            $table->timestamp('generated_at');
            $table->timestamps();

            $table->index(['child_profile_id', 'generated_at']);
        });

        Schema::create('parent_guides', function (Blueprint $table) {
            $table->id();
            $table->string('slug', 160)->unique();
            $table->string('title', 200);
            $table->string('summary', 350);
            $table->text('content_markdown');
            $table->string('target_grade_band', 10)->default('all')->index(); // 1-2 | 3-4 | 5-6 | all
            $table->foreignId('interest_category_id')->nullable()->constrained('interest_categories')->nullOnDelete();
            $table->unsignedTinyInteger('read_time_minutes')->default(4);
            $table->boolean('is_published')->default(true)->index();
            $table->timestamp('published_at')->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
            $table->softDeletes();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('parent_guides');
        Schema::dropIfExists('child_progress_reports');
        Schema::dropIfExists('parent_recommendations');
        Schema::dropIfExists('child_activity_logs');
        Schema::dropIfExists('child_favorite_careers');
        Schema::dropIfExists('child_achievements');
        Schema::dropIfExists('achievements');
    }
};
