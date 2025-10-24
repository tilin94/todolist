# Phases 5, 6, 7 - Summary Overview

These phases build background jobs, admin dashboard foundation, and admin features.

---

## Phase 5: Background Jobs & Scheduling (3-4 days)

**Git Milestone**: `v0.5-background-jobs`

### Key Tasks

**Sidekiq Workers**:
- `PullSyncWorker` - Async pull sync
- `PushSyncWorker` - Async push sync
- `SyncSchedulerWorker` - Cron job (every 5 min)
- `CleanupWorker` - Daily cleanup (2 AM)

**Error Tracking**:
- Implement `ErrorTracker` service
- Generate fingerprints: hash(class + message + top 3 frames)
- Deduplicate similar errors
- Increment occurrence counts

**Configuration** (`config/sidekiq.yml`):
```yaml
:concurrency: 5
:queues:
  - [critical, 5]
  - [default, 3]
  - [low, 1]

:schedule:
  sync_scheduler:
    cron: '*/5 * * * *'  # Every 5 minutes
    class: SyncSchedulerWorker

  cleanup:
    cron: '0 2 * * *'  # Daily at 2 AM
    class: CleanupWorker
```

**Reference**: docs/ARCHITECTURE.md:101-124, docs/ERROR_TRACKING.md

---

## Phase 6: Admin Dashboard Foundation (4-5 days)

**Git Milestone**: `v0.6-admin-foundation`

### Key Tasks

**Mobile-First Layout**:
- Create `app/views/layouts/admin.html.erb`
- Bottom navigation for mobile (thumb-friendly)
- Responsive sidebar for desktop (768px+)
- DaisyUI theme with dark mode toggle

**Hotwire/Turbo Setup**:
- Configure Turbo Frames for partial updates
- Add Turbo Streams for real-time updates
- Create Stimulus controllers

**Admin Namespace**:
```ruby
# config/routes.rb
namespace :admin do
  namespace :sync do
    get 'dashboard', to: 'dashboard#index'
    resources :sync_logs, only: [:index, :show]
    resources :error_logs, only: [:index, :show]
    resources :conflicts, only: [:index] do
      post :resolve, on: :member
    end
    resource :settings, only: [:edit, :update]
  end
end
```

**PWA Manifest** for mobile install capability

**Reference**: NOTES.txt:84-94, README.md:186-206

---

## Phase 7: Admin Dashboard Features (5-6 days)

**Git Milestone**: `v0.7-admin-features`

### Key Views

**1. Dashboard** (`admin/sync/dashboard#index`):
- Metrics cards: sync success rate, duration, conflicts
- Chart.js visualizations: sync trends, error distribution
- Health status indicators
- Recent activity feed

**2. Sync Logs** (`admin/sync/sync_logs#index`):
- Searchable table (ransack)
- Filter by status, operation, date range
- Infinite scroll (kaminari pagination)
- Export to CSV

**3. Error Logs** (`admin/sync/error_logs#index`):
- Grouped by fingerprint
- Occurrence counts
- Severity filtering
- Mark as resolved

**4. Conflicts** (`admin/sync/conflicts#index`):
- Side-by-side diff view
- Swipe gestures for mobile
- Manual resolution interface
- Resolution history

**5. Settings** (`admin/sync/settings#edit`):
- Sync interval configuration
- Batch size adjustment
- Retention periods
- Circuit breaker thresholds

**Realtime Updates**: Use Turbo Streams to push updates

**Reference**: README.md:186-206, docs/ARCHITECTURE.md

---

## Detailed Task Files

For detailed TODO lists, refer to:
- `PHASE_5_TASKS.md` (to be created if needed)
- `PHASE_6_TASKS.md` (to be created if needed)
- `PHASE_7_TASKS.md` (to be created if needed)

Or follow the patterns from Phase 1-4 task files.

---

## Agent Responsibilities

### Phase 5
- **rails-expert**: Create workers, configure Sidekiq, implement ErrorTracker
- **tdd-orchestrator**: Write worker specs, test cron scheduling, test error deduplication
- **product-owner-process-steward**: Validate scheduling matches docs

### Phase 6
- **ui-designer**: Design mobile-first layout, create responsive navigation, setup theme
- **rails-expert**: Create admin controllers, configure Turbo
- **tdd-orchestrator**: Write system specs for responsive layout
- **product-owner-process-steward**: Validate accessibility requirements

### Phase 7
- **ui-designer**: Design all dashboard views, create Chart.js visualizations
- **rails-expert**: Implement controllers, optimize queries, add pagination
- **tdd-orchestrator**: Write request and system specs
- **product-owner-process-steward**: Validate features match README requirements
