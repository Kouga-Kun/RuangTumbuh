<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('question_bank_import_batches', function (Blueprint $table) {
            $table->id();
            $table->string('source_code', 80)->index('qbib_source_idx');
            $table->string('file_name', 255);
            $table->string('file_sha256', 64)->nullable()->index('qbib_sha_idx');
            $table->unsignedInteger('total_rows')->default(0);
            $table->unsignedInteger('inserted_count')->default(0);
            $table->unsignedInteger('updated_count')->default(0);
            $table->unsignedInteger('skipped_count')->default(0);
            $table->unsignedInteger('flagged_count')->default(0);
            $table->unsignedInteger('error_count')->default(0);
            $table->json('validation_report')->nullable();
            $table->unsignedBigInteger('imported_by')->nullable();
            $table->timestamp('imported_at')->nullable();
            $table->timestamps();

            $table->foreign('imported_by', 'qbib_imported_by_fk')
                ->references('id')
                ->on('users')
                ->nullOnDelete();
        });

        Schema::create('ability_bank_questions', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('import_batch_id')->nullable();
            $table->string('source_code', 80)->default('MAJORFIT_INTERNAL_600_V1');
            $table->unsignedTinyInteger('grade_level');
            $table->string('grade_band', 10);
            $table->unsignedInteger('source_question_number');
            $table->string('subject', 80);
            $table->string('topic', 160);
            $table->string('difficulty', 30);
            $table->string('skill_domain', 60)->nullable();
            $table->text('question_text');
            $table->text('option_a');
            $table->text('option_b');
            $table->text('option_c');
            $table->text('option_d');
            $table->char('correct_option', 1);
            $table->text('explanation');
            $table->string('review_status', 30)->default('draft');
            $table->boolean('is_active')->default(false);
            $table->boolean('is_enrichment')->default(false);
            $table->json('quality_flags')->nullable();
            $table->text('review_notes')->nullable();
            $table->unsignedBigInteger('reviewed_by')->nullable();
            $table->timestamp('reviewed_at')->nullable();
            $table->string('content_hash', 64)->nullable();
            $table->timestamps();
            $table->softDeletes();

            $table->foreign('import_batch_id', 'abq_batch_fk')
                ->references('id')
                ->on('question_bank_import_batches')
                ->nullOnDelete();

            $table->foreign('reviewed_by', 'abq_reviewed_by_fk')
                ->references('id')
                ->on('users')
                ->nullOnDelete();

            $table->unique(
                ['source_code', 'grade_level', 'source_question_number'],
                'abq_src_grade_num_uniq'
            );
            $table->index(['grade_level', 'is_active', 'review_status'], 'abq_grade_active_status_idx');
            $table->index(['grade_level', 'subject', 'difficulty'], 'abq_grade_subj_diff_idx');
            $table->index(['review_status', 'is_active'], 'abq_status_active_idx');
            $table->index(['subject', 'topic'], 'abq_subj_topic_idx');
        });

        Schema::create('ability_bank_sessions', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('child_profile_id');
            $table->unsignedTinyInteger('grade_level_snapshot');
            $table->string('grade_band_snapshot', 10);
            $table->string('status', 20)->default('in_progress');
            $table->string('subject_filter', 80)->nullable();
            $table->string('topic_filter', 160)->nullable();
            $table->string('difficulty_filter', 30)->nullable();
            $table->json('subject_distribution')->nullable();
            $table->unsignedSmallInteger('question_count_requested')->default(10);
            $table->unsignedSmallInteger('question_count_actual')->default(0);
            $table->boolean('allow_repeat')->default(false);
            $table->json('questions_snapshot');
            $table->unsignedSmallInteger('current_question_index')->default(0);
            $table->string('idempotency_key', 100)->nullable();
            $table->unsignedSmallInteger('answered_count')->default(0);
            $table->unsignedSmallInteger('correct_count')->default(0);
            $table->unsignedSmallInteger('wrong_count')->default(0);
            $table->decimal('score_percentage', 5, 2)->nullable();
            $table->unsignedInteger('duration_seconds')->nullable();
            $table->unsignedSmallInteger('stars_earned')->default(0);
            $table->json('subject_breakdown')->nullable();
            $table->json('topic_breakdown')->nullable();
            $table->json('difficulty_breakdown')->nullable();
            $table->timestamp('started_at')->nullable();
            $table->timestamp('last_saved_at')->nullable();
            $table->timestamp('completed_at')->nullable();
            $table->timestamps();

            $table->foreign('child_profile_id', 'abs_child_fk')
                ->references('id')
                ->on('child_profiles')
                ->cascadeOnDelete();

            $table->unique('idempotency_key', 'abs_idem_key_uniq');
            $table->index(['child_profile_id', 'status', 'completed_at'], 'abs_child_status_comp_idx');
            $table->index(['child_profile_id', 'grade_level_snapshot'], 'abs_child_grade_idx');
        });

        Schema::create('ability_bank_answers', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('session_id');
            $table->unsignedBigInteger('child_profile_id');
            $table->unsignedBigInteger('question_id')->nullable();
            $table->unsignedSmallInteger('question_order');
            $table->string('subject', 80);
            $table->string('topic', 160);
            $table->string('difficulty', 30);
            $table->char('selected_option', 1);
            $table->char('correct_option_snapshot', 1);
            $table->boolean('is_correct')->nullable();
            $table->text('question_text_snapshot');
            $table->json('options_snapshot')->nullable();
            $table->text('selected_option_text_snapshot');
            $table->text('correct_option_text_snapshot');
            $table->text('explanation_snapshot');
            $table->timestamps();

            $table->foreign('session_id', 'aba_session_fk')
                ->references('id')
                ->on('ability_bank_sessions')
                ->cascadeOnDelete();

            $table->foreign('child_profile_id', 'aba_child_fk')
                ->references('id')
                ->on('child_profiles')
                ->cascadeOnDelete();

            $table->foreign('question_id', 'aba_question_fk')
                ->references('id')
                ->on('ability_bank_questions')
                ->nullOnDelete();

            $table->unique(['session_id', 'question_order'], 'aba_sess_order_uniq');
            $table->unique(['session_id', 'question_id'], 'aba_sess_q_uniq');
            $table->index(['child_profile_id', 'question_id'], 'aba_child_q_idx');
            $table->index(['child_profile_id', 'subject', 'difficulty'], 'aba_child_subj_diff_idx');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('ability_bank_answers');
        Schema::dropIfExists('ability_bank_sessions');
        Schema::dropIfExists('ability_bank_questions');
        Schema::dropIfExists('question_bank_import_batches');
    }
};
