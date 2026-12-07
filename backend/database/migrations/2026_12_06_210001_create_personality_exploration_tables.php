<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('personality_dimensions')) {
            Schema::create('personality_dimensions', function (Blueprint $table) {
                $table->id();
                $table->string('code', 40)->unique();
                $table->string('name', 140);
                $table->string('kid_label', 120);
                $table->text('description');
                $table->text('parent_note')->nullable();
                $table->string('non_diagnostic_note', 320)->nullable();
                $table->string('icon_key', 50)->default('psychology');
                $table->string('color_hex', 20)->default('#2563EB');
                $table->unsignedSmallInteger('sort_order')->default(1);
                $table->boolean('is_active')->default(true)->index();
                $table->timestamps();
            });
        }

        if (! Schema::hasTable('personality_questions')) {
            Schema::create('personality_questions', function (Blueprint $table) {
                $table->id();
                $table->string('code', 80)->unique();
                $table->foreignId('dimension_id')
                    ->constrained('personality_dimensions', 'id', 'pq_dim_fk')
                    ->cascadeOnDelete();
                $table->string('grade_band', 10)->index(); // 1-2 | 3-4 | 5-6
                $table->text('prompt_text');
                $table->text('context_story')->nullable();
                $table->string('illustration_key', 60)->nullable();
                $table->text('audio_transcript')->nullable();
                $table->unsignedSmallInteger('sort_order')->default(1);
                $table->boolean('is_active')->default(true)->index();
                $table->foreignId('created_by')
                    ->nullable()
                    ->constrained('users', 'id', 'pq_creator_fk')
                    ->nullOnDelete();
                $table->timestamps();
                $table->softDeletes();

                $table->index(['grade_band', 'dimension_id', 'is_active'], 'pq_band_dim_active_idx');
            });
        }

        if (! Schema::hasTable('personality_question_options')) {
            Schema::create('personality_question_options', function (Blueprint $table) {
                $table->id();
                $table->foreignId('question_id')
                    ->constrained('personality_questions', 'id', 'pqo_question_fk')
                    ->cascadeOnDelete();
                $table->string('option_label', 10);
                $table->text('option_text');
                $table->string('tendency_code', 50)->index();
                $table->string('tendency_label', 120);
                $table->string('behavior_summary', 300);
                // introvert_leaning | extrovert_leaning | balanced | situational | null (NEVER omnivert)
                $table->string('social_spectrum_signal', 30)->nullable()->index();
                $table->string('illustration_key', 60)->nullable();
                $table->unsignedSmallInteger('sort_order')->default(1);
                $table->timestamps();
                $table->softDeletes();

                $table->index(['question_id', 'sort_order'], 'pqo_q_sort_idx');
            });
        }

        if (! Schema::hasTable('personality_sessions')) {
            Schema::create('personality_sessions', function (Blueprint $table) {
                $table->id();
                $table->foreignId('child_profile_id')
                    ->constrained('child_profiles', 'id', 'ps_child_fk')
                    ->cascadeOnDelete();
                $table->unsignedTinyInteger('grade_level_snapshot');
                $table->string('grade_band_snapshot', 10);
                $table->string('status', 20)->default('in_progress')->index(); // in_progress | completed | abandoned
                $table->json('question_ids_snapshot');
                $table->unsignedSmallInteger('current_question_index')->default(0);
                $table->string('idempotency_key', 80)->nullable()->unique();
                $table->timestamp('started_at');
                $table->timestamp('last_saved_at')->nullable();
                $table->timestamp('completed_at')->nullable();
                $table->timestamps();

                $table->index(['child_profile_id', 'status'], 'ps_child_status_idx');
                $table->index(['child_profile_id', 'started_at'], 'ps_child_started_idx');
            });
        }

        if (! Schema::hasTable('personality_answers')) {
            Schema::create('personality_answers', function (Blueprint $table) {
                $table->id();
                $table->foreignId('session_id')
                    ->constrained('personality_sessions', 'id', 'pa_session_fk')
                    ->cascadeOnDelete();
                $table->foreignId('question_id')
                    ->nullable()
                    ->constrained('personality_questions', 'id', 'pa_question_fk')
                    ->nullOnDelete();
                $table->foreignId('option_id')
                    ->nullable()
                    ->constrained('personality_question_options', 'id', 'pa_option_fk')
                    ->nullOnDelete();
                $table->string('dimension_code', 40)->index();
                $table->string('tendency_code_snapshot', 50);
                $table->string('tendency_label_snapshot', 120);
                $table->string('social_signal_snapshot', 30)->nullable();
                $table->text('question_text_snapshot');
                $table->text('option_text_snapshot');
                $table->string('behavior_summary_snapshot', 300);
                $table->timestamps();

                $table->unique(['session_id', 'question_id'], 'pa_sess_q_uniq');
            });
        }

        if (! Schema::hasTable('personality_results')) {
            Schema::create('personality_results', function (Blueprint $table) {
                $table->id();
                $table->foreignId('session_id')
                    ->unique()
                    ->constrained('personality_sessions', 'id', 'pr_session_fk')
                    ->cascadeOnDelete();
                $table->foreignId('child_profile_id')
                    ->constrained('child_profiles', 'id', 'pr_child_fk')
                    ->cascadeOnDelete();
                $table->unsignedTinyInteger('grade_level_snapshot');
                $table->string('grade_band_snapshot', 10);
                $table->unsignedSmallInteger('answered_count');
                $table->unsignedSmallInteger('expected_count');
                $table->string('kid_title', 160);
                $table->text('kid_summary');
                $table->json('kid_comfort_highlights');
                $table->text('kid_new_situation_note');
                $table->json('kid_activity_suggestions');
                $table->text('parent_general_summary');
                // introvert_tendency | extrovert_tendency | ambivert_mixed | situational_flexible | insufficient_pattern
                $table->string('social_pattern_code', 40)->index();
                $table->string('social_pattern_headline', 220);
                $table->text('social_pattern_explanation');
                $table->text('social_pattern_educational_note')->nullable();
                $table->json('dimensions_summary');
                $table->json('comfort_situations');
                $table->json('parent_support_recommendations');
                $table->json('supportive_context_notes')->nullable();
                $table->text('disclaimer');
                $table->timestamp('calculated_at')->index();
                $table->timestamps();

                $table->index(['child_profile_id', 'calculated_at'], 'pr_child_calc_idx');
            });
        }

        if (! Schema::hasTable('parent_personality_observations')) {
            Schema::create('parent_personality_observations', function (Blueprint $table) {
                $table->id();
                $table->foreignId('child_profile_id')
                    ->constrained('child_profiles', 'id', 'ppo_child_fk')
                    ->cascadeOnDelete();
                $table->foreignId('parent_user_id')
                    ->constrained('users', 'id', 'ppo_parent_fk')
                    ->cascadeOnDelete();
                $table->string('dimension_code', 40)->default('GENERAL')->index();
                $table->string('context_setting', 40)->default('rumah');
                $table->json('observed_tags')->nullable();
                $table->text('notes')->nullable();
                $table->date('observed_on')->nullable();
                $table->timestamps();
                $table->softDeletes();

                $table->index(['child_profile_id', 'created_at'], 'ppo_child_created_idx');
            });
        }

        if (! Schema::hasTable('personality_education_materials')) {
            Schema::create('personality_education_materials', function (Blueprint $table) {
                $table->id();
                $table->string('slug', 120)->unique();
                $table->string('section_type', 40)->index(); // intro | spectrum_term | myth_vs_fact | mixed_tendency | parenting_guide | practical_tips
                $table->string('term_key', 30)->nullable()->index(); // introvert | ekstrovert | ambivert | omnivert | situational
                $table->string('title', 200);
                $table->string('subtitle', 260)->nullable();
                $table->text('summary');
                $table->boolean('is_popular_term_only')->default(false);
                $table->text('popular_term_notice')->nullable();
                $table->json('body_paragraphs')->nullable();
                $table->json('characteristics')->nullable();
                $table->json('child_behavior_examples')->nullable();
                $table->json('common_misunderstandings')->nullable();
                $table->json('positive_potentials')->nullable();
                $table->json('comfort_needs')->nullable();
                $table->json('parent_guidance')->nullable();
                $table->json('suggested_activities')->nullable();
                $table->string('comparison_overview', 260)->nullable();
                $table->string('comparison_key_note', 260)->nullable();
                $table->unsignedSmallInteger('sort_order')->default(1);
                $table->boolean('is_active')->default(true)->index();
                $table->foreignId('created_by')
                    ->nullable()
                    ->constrained('users', 'id', 'pem_creator_fk')
                    ->nullOnDelete();
                $table->timestamps();
                $table->softDeletes();
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('personality_education_materials');
        Schema::dropIfExists('parent_personality_observations');
        Schema::dropIfExists('personality_results');
        Schema::dropIfExists('personality_answers');
        Schema::dropIfExists('personality_sessions');
        Schema::dropIfExists('personality_question_options');
        Schema::dropIfExists('personality_questions');
        Schema::dropIfExists('personality_dimensions');
    }
};
