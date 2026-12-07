<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('interest_categories', function (Blueprint $table) {
            $table->id();
            $table->string('code', 30)->unique();
            $table->string('name', 120);
            $table->string('kid_label', 120);
            $table->text('description')->nullable();
            $table->text('parent_explanation')->nullable();
            $table->string('icon_key', 50)->default('star');
            $table->string('color_hex', 20)->default('#2563EB');
            $table->unsignedInteger('sort_order')->default(0);
            $table->boolean('is_active')->default(true)->index();
            $table->timestamps();
        });

        Schema::create('sd_activities', function (Blueprint $table) {
            $table->id();
            $table->string('code', 60)->index();
            $table->unsignedInteger('version')->default(1);
            $table->string('module_type', 30)->index(); // interest_exploration | ability_challenge
            $table->string('grade_band', 10)->index(); // 1-2 | 3-4 | 5-6
            $table->string('title', 180);
            $table->string('kid_title', 180);
            $table->text('description')->nullable();
            $table->text('instructions')->nullable();
            $table->text('audio_intro_text')->nullable();
            $table->string('audio_intro_url')->nullable();
            $table->string('illustration_key', 60)->nullable();
            $table->unsignedTinyInteger('estimated_minutes')->default(5);
            $table->unsignedSmallInteger('reward_stars')->default(10);
            $table->boolean('is_active')->default(true)->index();
            $table->timestamp('archived_at')->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
            $table->softDeletes();

            $table->unique(['code', 'version']);
            $table->index(['module_type', 'grade_band', 'is_active'], 'sd_act_mod_band_active_idx');
        });

        Schema::create('sd_activity_questions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('activity_id')->constrained('sd_activities')->cascadeOnDelete();
            $table->foreignId('interest_category_id')->nullable()->constrained('interest_categories')->nullOnDelete();
            $table->string('skill_domain', 30)->nullable()->index(); // LITERACY | NUMERACY | LOGIC | SPATIAL | CREATIVITY
            $table->text('prompt_text');
            $table->string('question_format', 30)->default('picture_choice'); // picture_choice | story_choice | puzzle_mcq | scale_3
            $table->string('difficulty_level', 20)->default('easy'); // easy | medium | hard
            $table->string('illustration_key', 60)->nullable();
            $table->string('media_image_url')->nullable();
            $table->string('media_audio_url')->nullable();
            $table->text('audio_transcript')->nullable();
            $table->text('hint_text')->nullable();
            $table->decimal('weight', 5, 2)->default(1.00);
            $table->unsignedInteger('sort_order')->default(0);
            $table->boolean('is_active')->default(true)->index();
            $table->timestamps();
            $table->softDeletes();

            $table->index(['activity_id', 'sort_order']);
        });

        Schema::create('sd_activity_options', function (Blueprint $table) {
            $table->id();
            $table->foreignId('question_id')->constrained('sd_activity_questions')->cascadeOnDelete();
            $table->string('option_label', 20);
            $table->text('option_text');
            $table->string('illustration_key', 60)->nullable();
            $table->string('media_image_url')->nullable();
            $table->string('media_audio_url')->nullable();
            $table->integer('score_value')->default(0);
            $table->boolean('is_correct')->default(false);
            $table->foreignId('mapped_interest_category_id')->nullable()->constrained('interest_categories')->nullOnDelete();
            $table->unsignedInteger('sort_order')->default(0);
            $table->timestamps();

            $table->index(['question_id', 'sort_order']);
        });

        Schema::create('child_activity_attempts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('child_profile_id')->constrained('child_profiles')->cascadeOnDelete();
            $table->foreignId('activity_id')->constrained('sd_activities')->cascadeOnDelete();
            $table->string('module_type', 30)->index();
            $table->unsignedInteger('activity_version')->default(1);
            $table->string('grade_band_snapshot', 10);
            $table->string('status', 20)->default('in_progress')->index(); // in_progress | completed | abandoned
            $table->unsignedInteger('current_question_index')->default(0);
            $table->string('idempotency_key', 80)->nullable()->unique();
            $table->timestamp('started_at');
            $table->timestamp('last_saved_at')->nullable();
            $table->timestamp('completed_at')->nullable();
            $table->timestamps();

            $table->index(['child_profile_id', 'status']);
            $table->index(['child_profile_id', 'activity_id', 'status'], 'child_att_profile_act_status_idx');
        });

        Schema::create('child_activity_answers', function (Blueprint $table) {
            $table->id();
            $table->foreignId('attempt_id')->constrained('child_activity_attempts')->cascadeOnDelete();
            $table->foreignId('question_id')->constrained('sd_activity_questions')->cascadeOnDelete();
            $table->foreignId('option_id')->nullable()->constrained('sd_activity_options')->nullOnDelete();
            $table->json('response_payload')->nullable();
            $table->boolean('is_correct')->nullable();
            $table->decimal('earned_score', 8, 2)->nullable();
            $table->timestamps();

            $table->unique(['attempt_id', 'question_id']);
        });

        Schema::create('child_activity_results', function (Blueprint $table) {
            $table->id();
            $table->foreignId('attempt_id')->unique()->constrained('child_activity_attempts')->cascadeOnDelete();
            $table->foreignId('child_profile_id')->constrained('child_profiles')->cascadeOnDelete();
            $table->foreignId('activity_id')->constrained('sd_activities')->cascadeOnDelete();
            $table->string('module_type', 30)->index();
            $table->unsignedInteger('activity_version')->default(1);
            $table->string('grade_band_snapshot', 10);
            $table->unsignedSmallInteger('stars_earned')->default(0);
            $table->decimal('overall_score', 6, 2)->default(0);
            $table->json('dominant_categories')->nullable();
            $table->text('kid_feedback')->nullable();
            $table->text('parent_summary')->nullable();
            $table->json('interpretation')->nullable();
            $table->timestamp('calculated_at');
            $table->timestamps();

            $table->index(['child_profile_id', 'module_type', 'calculated_at'], 'child_res_profile_mod_calc_idx');
        });

        Schema::create('child_activity_result_details', function (Blueprint $table) {
            $table->id();
            $table->foreignId('result_id')->constrained('child_activity_results')->cascadeOnDelete();
            $table->string('domain_code', 30);
            $table->string('domain_name', 120);
            $table->decimal('raw_score', 8, 2)->default(0);
            $table->decimal('max_score', 8, 2)->default(0);
            $table->decimal('normalized_score', 6, 2)->default(0);
            $table->unsignedInteger('rank')->default(1);
            $table->text('interpretation')->nullable();
            $table->timestamps();

            $table->unique(['result_id', 'domain_code']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('child_activity_result_details');
        Schema::dropIfExists('child_activity_results');
        Schema::dropIfExists('child_activity_answers');
        Schema::dropIfExists('child_activity_attempts');
        Schema::dropIfExists('sd_activity_options');
        Schema::dropIfExists('sd_activity_questions');
        Schema::dropIfExists('sd_activities');
        Schema::dropIfExists('interest_categories');
    }
};
