<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('home_activity_templates')) {
            Schema::create('home_activity_templates', function (Blueprint $table) {
                $table->id();
                $table->string('code', 80)->unique();
                $table->string('category_code', 40)->index();
                $table->string('category_name', 120);
                $table->string('grade_band', 10)->index(); // 1-2 | 3-4 | 5-6
                $table->string('title', 180);
                $table->string('short_description', 350);
                $table->json('primary_interest_codes')->nullable(); // ['ART', 'MAKER', ...]
                $table->json('primary_skill_domains')->nullable(); // ['NUMERACY', 'LITERACY', 'LOGIC', 'SPATIAL']
                $table->json('potentials_explored');
                $table->text('benefit_explanation');
                $table->json('materials');
                $table->json('steps');
                $table->string('duration_label', 80);
                $table->json('parent_role');
                $table->json('observation_points');
                $table->text('safety_notes');
                $table->text('default_reason');
                $table->unsignedSmallInteger('sort_order')->default(1);
                $table->boolean('is_active')->default(true)->index();
                $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
                $table->timestamps();
                $table->softDeletes();

                $table->index(['category_code', 'grade_band', 'is_active'], 'hat_cat_band_active_idx');
            });
        }

        if (! Schema::hasTable('child_home_activity_recommendations')) {
            Schema::create('child_home_activity_recommendations', function (Blueprint $table) {
                $table->id();
                $table->foreignId('parent_recommendation_id')
                    ->nullable()
                    ->constrained('parent_recommendations', 'id', 'char_parent_rec_fk')
                    ->cascadeOnDelete();
                $table->foreignId('child_profile_id')
                    ->constrained('child_profiles', 'id', 'char_child_profile_fk')
                    ->cascadeOnDelete();
                $table->foreignId('template_id')
                    ->nullable()
                    ->constrained('home_activity_templates', 'id', 'char_template_fk')
                    ->nullOnDelete();
                $table->unsignedTinyInteger('rank_order')->default(1);
                $table->string('recommendation_mode', 30)->default('personalized'); // personalized | initial_exploration
                $table->string('priority_label', 60)->default('Eksplorasi Variatif');
                $table->decimal('priority_score', 6, 2)->default(0);
                $table->string('category_code', 40)->index();
                $table->string('category_name', 120);
                $table->string('title', 180);
                $table->text('reason');
                $table->json('potentials_explored');
                $table->text('benefit_explanation');
                $table->json('materials');
                $table->json('steps');
                $table->string('duration_label', 80);
                $table->json('parent_role');
                $table->json('observation_points');
                $table->string('observation_disclaimer', 320);
                $table->text('safety_notes');
                $table->unsignedTinyInteger('grade_level_snapshot');
                $table->string('grade_band_snapshot', 10);
                $table->json('data_sources')->nullable();
                $table->string('batch_key', 64)->index();
                $table->timestamp('generated_at')->index();
                $table->timestamps();

                $table->index(['child_profile_id', 'generated_at'], 'char_child_gen_idx');
                $table->index(['child_profile_id', 'batch_key', 'rank_order'], 'char_child_batch_rank_idx');
            });
        }

        Schema::table('parent_recommendations', function (Blueprint $table) {
            if (! Schema::hasColumn('parent_recommendations', 'is_initial_exploration')) {
                $table->boolean('is_initial_exploration')->default(false)->after('grade_band_snapshot');
            }
            if (! Schema::hasColumn('parent_recommendations', 'data_sources')) {
                $table->json('data_sources')->nullable()->after('suggested_careers');
            }
        });
    }

    public function down(): void
    {
        Schema::table('parent_recommendations', function (Blueprint $table) {
            if (Schema::hasColumn('parent_recommendations', 'data_sources')) {
                $table->dropColumn('data_sources');
            }
            if (Schema::hasColumn('parent_recommendations', 'is_initial_exploration')) {
                $table->dropColumn('is_initial_exploration');
            }
        });

        Schema::dropIfExists('child_home_activity_recommendations');
        Schema::dropIfExists('home_activity_templates');
    }
};
