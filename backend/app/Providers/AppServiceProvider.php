<?php

namespace App\Providers;

use App\Models\ChildActivityAttempt;
use App\Models\ChildProfile;
use App\Models\ChildProgressReport;
use App\Policies\ChildActivityAttemptPolicy;
use App\Policies\ChildProfilePolicy;
use App\Policies\ChildProgressReportPolicy;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        //
    }

    public function boot(): void
    {
        Gate::policy(ChildProfile::class, ChildProfilePolicy::class);
        Gate::policy(ChildActivityAttempt::class, ChildActivityAttemptPolicy::class);
        Gate::policy(ChildProgressReport::class, ChildProgressReportPolicy::class);

        RateLimiter::for('auth', function (Request $request) {
            return Limit::perMinute(15)->by($request->ip().'|'.strtolower((string) $request->input('email')));
        });

        RateLimiter::for('pin', function (Request $request) {
            return Limit::perMinute(6)->by(($request->user()?->id ?: $request->ip()).'|pin');
        });

        RateLimiter::for('api', function (Request $request) {
            return Limit::perMinute(120)->by($request->user()?->id ?: $request->ip());
        });
    }
}
