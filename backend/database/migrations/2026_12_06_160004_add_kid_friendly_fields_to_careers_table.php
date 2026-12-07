<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('careers', function (Blueprint $table) {
            $table->string('kid_friendly_title', 180)->nullable()->after('title');
            $table->text('kid_friendly_description')->nullable()->after('description');
            $table->json('kid_fun_facts')->nullable()->after('kid_friendly_description');
            $table->json('kid_daily_activities')->nullable()->after('kid_fun_facts');
            $table->string('illustration_key', 60)->nullable()->after('kid_daily_activities');
            $table->string('audio_url')->nullable()->after('illustration_key');
            $table->unsignedTinyInteger('min_grade_level')->default(1)->after('audio_url')->index();
            $table->boolean('is_kid_visible')->default(true)->after('min_grade_level')->index();
        });

        Schema::create('career_interest_category', function (Blueprint $table) {
            $table->id();
            $table->foreignId('career_id')->constrained('careers')->cascadeOnDelete();
            $table->foreignId('interest_category_id')->constrained('interest_categories')->cascadeOnDelete();
            $table->timestamps();

            $table->unique(['career_id', 'interest_category_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('career_interest_category');

        Schema::table('careers', function (Blueprint $table) {
            $table->dropColumn([
                'kid_friendly_title',
                'kid_friendly_description',
                'kid_fun_facts',
                'kid_daily_activities',
                'illustration_key',
                'audio_url',
                'min_grade_level',
                'is_kid_visible',
            ]);
        });
    }
};
