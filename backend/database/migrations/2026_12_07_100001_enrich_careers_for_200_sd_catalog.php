<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('careers', function (Blueprint $table) {
            $table->json('secondary_categories')->nullable()->after('category');
            $table->string('short_description', 320)->nullable()->after('kid_friendly_description');
            $table->text('purpose')->nullable()->after('short_description');
            $table->string('who_they_help', 255)->nullable()->after('purpose');
            $table->string('workplace', 255)->nullable()->after('who_they_help');
            $table->json('work_environment_examples')->nullable()->after('workplace');
            $table->json('tools_used')->nullable()->after('work_environment_examples');
            $table->json('soft_skills')->nullable()->after('required_skills');
            $table->json('related_subjects')->nullable()->after('soft_skills');
            $table->json('exploration_activities')->nullable()->after('kid_daily_activities');
            $table->json('grade_band_content')->nullable()->after('exploration_activities');
            $table->string('image_url', 500)->nullable()->after('illustration_key');
            $table->string('catalog_batch', 30)->default('core_108')->after('is_kid_visible')->index('careers_batch_idx');
        });

        Schema::create('career_interest_exploration_domain', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('career_id');
            $table->unsignedBigInteger('domain_id');
            $table->unsignedTinyInteger('relevance_weight')->default(2); // 3=utama, 2=erat, 1=pendukung
            $table->timestamps();

            $table->foreign('career_id', 'cied_career_fk')
                ->references('id')
                ->on('careers')
                ->cascadeOnDelete();

            $table->foreign('domain_id', 'cied_domain_fk')
                ->references('id')
                ->on('interest_exploration_domains')
                ->cascadeOnDelete();

            $table->unique(['career_id', 'domain_id'], 'cied_career_domain_uniq');
            $table->index(['domain_id', 'relevance_weight'], 'cied_domain_weight_idx');
        });

        Schema::create('child_career_explorations', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('child_profile_id');
            $table->unsignedBigInteger('career_id');
            $table->unsignedInteger('view_count')->default(1);
            $table->json('tried_activities')->nullable();
            $table->timestamp('first_viewed_at')->nullable();
            $table->timestamp('last_viewed_at')->nullable();
            $table->timestamps();

            $table->foreign('child_profile_id', 'cce_child_fk')
                ->references('id')
                ->on('child_profiles')
                ->cascadeOnDelete();

            $table->foreign('career_id', 'cce_career_fk')
                ->references('id')
                ->on('careers')
                ->cascadeOnDelete();

            $table->unique(['child_profile_id', 'career_id'], 'cce_child_career_uniq');
            $table->index(['child_profile_id', 'last_viewed_at'], 'cce_child_last_idx');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('child_career_explorations');
        Schema::dropIfExists('career_interest_exploration_domain');

        Schema::table('careers', function (Blueprint $table) {
            $table->dropIndex('careers_batch_idx');
            $table->dropColumn([
                'secondary_categories',
                'short_description',
                'purpose',
                'who_they_help',
                'workplace',
                'work_environment_examples',
                'tools_used',
                'soft_skills',
                'related_subjects',
                'exploration_activities',
                'grade_band_content',
                'image_url',
                'catalog_batch',
            ]);
        });
    }
};
