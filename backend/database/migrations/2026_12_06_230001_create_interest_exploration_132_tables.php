<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('interest_exploration_domains', function (Blueprint $table) {
            $table->id();
            $table->string('code', 12)->unique('ied_code_uniq');
            $table->string('name', 120);
            $table->string('short_name', 80);
            $table->string('kid_label', 120);
            $table->string('domain_group', 30)->default('riasec'); // riasec | context_extension
            $table->json('related_riasec_codes')->nullable(); // Informational overlap only; NEVER double-counted
            $table->string('mapped_home_interest_code', 30)->nullable();
            $table->json('mapped_home_category_codes')->nullable();
            $table->text('description');
            $table->text('parent_guidance');
            $table->json('sample_activities')->nullable();
            $table->string('icon_key', 40)->default('explore');
            $table->string('color_hex', 16)->default('#2563EB');
            $table->unsignedTinyInteger('sort_order')->default(1);
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        Schema::create('interest_exploration_questions', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('domain_id');
            $table->string('code', 32)->unique('ieq_code_uniq');
            $table->string('grade_band', 10); // 1-2 | 3-4 | 5-6
            $table->unsignedTinyInteger('item_number')->default(1);
            $table->text('question_text');
            $table->json('response_options')->nullable();
            $table->json('related_riasec_codes')->nullable();
            $table->string('source_version', 40)->default('PDF_V1_132');
            $table->boolean('is_active')->default(true);
            $table->unsignedSmallInteger('sort_order')->default(0);
            $table->unsignedBigInteger('updated_by')->nullable();
            $table->timestamps();
            $table->softDeletes();

            $table->foreign('domain_id', 'ieq_domain_fk')
                ->references('id')
                ->on('interest_exploration_domains')
                ->cascadeOnDelete();

            $table->foreign('updated_by', 'ieq_updated_by_fk')
                ->references('id')
                ->on('users')
                ->nullOnDelete();

            $table->index(['grade_band', 'is_active'], 'ieq_band_active_idx');
            $table->index(['domain_id', 'grade_band', 'item_number'], 'ieq_dom_band_item_idx');
        });

        Schema::create('interest_exploration_sessions', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('child_profile_id');
            $table->unsignedTinyInteger('grade_level_snapshot');
            $table->string('grade_band_snapshot', 10);
            $table->unsignedSmallInteger('cycle_number')->default(1);
            $table->unsignedTinyInteger('session_in_cycle')->default(1);
            $table->string('status', 20)->default('in_progress'); // in_progress | completed | abandoned
            $table->json('questions_snapshot');
            $table->unsignedTinyInteger('total_questions')->default(11);
            $table->unsignedTinyInteger('answered_count')->default(0);
            $table->unsignedTinyInteger('valid_answered_count')->default(0);
            $table->unsignedTinyInteger('null_answered_count')->default(0);
            $table->unsignedTinyInteger('current_question_index')->default(0);
            $table->string('idempotency_key', 100)->nullable()->unique('ies_idem_uniq');
            $table->unsignedTinyInteger('stars_earned')->default(0);
            $table->timestamp('started_at')->nullable();
            $table->timestamp('last_saved_at')->nullable();
            $table->timestamp('completed_at')->nullable();
            $table->timestamps();

            $table->foreign('child_profile_id', 'ies_child_fk')
                ->references('id')
                ->on('child_profiles')
                ->cascadeOnDelete();

            $table->index(['child_profile_id', 'grade_band_snapshot', 'cycle_number'], 'ies_child_band_cyc_idx');
            $table->index(['child_profile_id', 'status', 'completed_at'], 'ies_child_stat_comp_idx');
        });

        Schema::create('interest_exploration_answers', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('session_id');
            $table->unsignedBigInteger('child_profile_id');
            $table->unsignedBigInteger('question_id')->nullable();
            $table->unsignedBigInteger('domain_id');
            $table->string('domain_code', 12);
            $table->unsignedTinyInteger('question_order');
            $table->string('question_code_snapshot', 32);
            $table->text('question_text_snapshot');
            $table->string('response_code', 32); // very_interested | interested | unknown_not_tried | not_interested
            $table->string('response_label_snapshot', 80);
            $table->unsignedTinyInteger('response_score')->nullable(); // 3, 2, NULL (never 0!), or 0
            $table->timestamp('answered_at')->nullable();
            $table->timestamps();

            $table->foreign('session_id', 'iea_session_fk')
                ->references('id')
                ->on('interest_exploration_sessions')
                ->cascadeOnDelete();

            $table->foreign('child_profile_id', 'iea_child_fk')
                ->references('id')
                ->on('child_profiles')
                ->cascadeOnDelete();

            $table->foreign('question_id', 'iea_question_fk')
                ->references('id')
                ->on('interest_exploration_questions')
                ->nullOnDelete();

            $table->foreign('domain_id', 'iea_domain_fk')
                ->references('id')
                ->on('interest_exploration_domains')
                ->cascadeOnDelete();

            $table->unique(['session_id', 'question_order'], 'iea_sess_order_uniq');
            $table->unique(['session_id', 'question_id'], 'iea_sess_q_uniq');
            $table->index(['child_profile_id', 'domain_code'], 'iea_child_dom_idx');
            $table->index(['child_profile_id', 'question_id'], 'iea_child_q_idx');
        });

        Schema::create('interest_exploration_snapshots', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('child_profile_id');
            $table->unsignedBigInteger('session_id')->unique('iesn_sess_uniq');
            $table->unsignedTinyInteger('grade_level_snapshot');
            $table->string('grade_band_snapshot', 10);
            $table->unsignedSmallInteger('cycle_number')->default(1);
            $table->unsignedTinyInteger('session_in_cycle')->default(1);
            $table->unsignedSmallInteger('sessions_completed_total')->default(1);
            $table->unsignedSmallInteger('questions_answered_cumulative')->default(0);
            $table->unsignedSmallInteger('valid_answers_cumulative')->default(0);
            $table->unsignedSmallInteger('null_answers_cumulative')->default(0);
            $table->decimal('completeness_percentage', 5, 2)->default(0);
            $table->json('session_domain_breakdown');
            $table->json('cumulative_domain_scores');
            $table->json('emerging_domains');
            $table->json('needs_exploration_domains');
            $table->text('kid_summary');
            $table->text('parent_summary');
            $table->timestamp('calculated_at');
            $table->timestamps();

            $table->foreign('child_profile_id', 'iesn_child_fk')
                ->references('id')
                ->on('child_profiles')
                ->cascadeOnDelete();

            $table->foreign('session_id', 'iesn_sess_fk')
                ->references('id')
                ->on('interest_exploration_sessions')
                ->cascadeOnDelete();

            $table->index(['child_profile_id', 'calculated_at'], 'iesn_child_calc_idx');
        });

        Schema::create('interest_exploration_domain_scores', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('child_profile_id');
            $table->unsignedBigInteger('domain_id');
            $table->string('domain_code', 12);
            $table->string('grade_band', 10);
            $table->unsignedBigInteger('snapshot_id')->nullable();
            $table->decimal('interest_score', 5, 2)->nullable(); // NULL when valid_answers_count === 0
            $table->unsignedSmallInteger('raw_score_sum')->default(0);
            $table->unsignedSmallInteger('valid_answers_count')->default(0);
            $table->unsignedSmallInteger('null_answers_count')->default(0);
            $table->unsignedSmallInteger('total_answers_count')->default(0);
            $table->decimal('completeness_percentage', 5, 2)->default(0);
            $table->string('sufficiency_level', 30)->default('insufficient_data');
            $table->string('interpretation_code', 40)->default('insufficient_data');
            $table->string('interpretation_label', 100);
            $table->text('interpretation_description');
            $table->boolean('can_show_tendency')->default(false);
            $table->timestamp('calculated_at');
            $table->timestamps();

            $table->foreign('child_profile_id', 'ieds_child_fk')
                ->references('id')
                ->on('child_profiles')
                ->cascadeOnDelete();

            $table->foreign('domain_id', 'ieds_dom_fk')
                ->references('id')
                ->on('interest_exploration_domains')
                ->cascadeOnDelete();

            $table->foreign('snapshot_id', 'ieds_snap_fk')
                ->references('id')
                ->on('interest_exploration_snapshots')
                ->nullOnDelete();

            $table->unique(['child_profile_id', 'grade_band', 'domain_id'], 'ieds_child_band_dom_uniq');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('interest_exploration_domain_scores');
        Schema::dropIfExists('interest_exploration_snapshots');
        Schema::dropIfExists('interest_exploration_answers');
        Schema::dropIfExists('interest_exploration_sessions');
        Schema::dropIfExists('interest_exploration_questions');
        Schema::dropIfExists('interest_exploration_domains');
    }
};
