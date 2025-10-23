# System Architecture

## Overview

The synchronization system follows a service-oriented architecture with clear separation of concerns:

```
┌─────────────────────────────────────────────────────────────┐
│                      Admin Dashboard (UI)                     │
│              DaisyUI + Hotwire/Turbo + Stimulus              │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│                   Rails API + Controllers                     │
└────────┬──────────────────────────────────┬─────────────────┘
         │                                  │
         ▼                                  ▼
┌──────────────────┐              ┌──────────────────────┐
│  Sync Services   │              │  Background Workers  │
│  • Orchestrator  │◄────────────►│  • SyncScheduler     │
│  • PullService   │              │  • PullSyncWorker    │
│  • PushService   │              │  • PushSyncWorker    │
│  • ConflictRes   │              │  • CleanupWorker     │
│  • ErrorTracker  │              └──────────┬───────────┘
└────────┬─────────┘                         │
         │                                   │
         ▼                                   ▼
┌──────────────────┐              ┌──────────────────────┐
│ ExternalAPIClient│              │  Sidekiq + Redis     │
│  • Retry Logic   │              │  (Job Queue)         │
│  • Circuit Break │              └──────────────────────┘
│  • URL Mapping   │
└────────┬─────────┘
         │
         ▼
┌──────────────────────────────────────────────────────────────┐
│                      PostgreSQL 15                             │
│  • TodoLists/TodoItems (with sync metadata)                   │
│  • sync_logs (audit trail)                                     │
│  • error_logs (custom error tracking)                         │
│  • sync_metadata (global state)                               │
└────────────────────────────────────────────────────────────────┘
```

---

## Core Components

### 1. Service Objects (`app/services/sync/`)

**Purpose**: Encapsulate business logic for sync operations

#### Orchestrator

**Responsibility**: Coordinates full bidirectional sync workflow

**Key Methods**:
- `perform` - Execute full sync (pull → push → cleanup)
- `check_circuit_breaker` - Verify external API health before sync
- `update_sync_metadata` - Track last sync time, success rate

**Dependencies**: PullService, PushService, CircuitBreaker, ErrorTracker

#### PullService

**Responsibility**: Fetch external data and update local records

**Key Methods**:
- `call` - Execute pull sync
- `fetch_external_todolists` - GET /todolists from external API (with caching)
- `sync_todolist` - Create or update local TodoList
- `sync_todoitems` - Recursively sync nested items
- `detect_conflicts` - Compare timestamps, log if both sides modified

**Conflict Resolution**: Last-write-wins based on `updated_at`

#### PushService

**Responsibility**: Send local changes to external API

**Key Methods**:
- `call` - Execute push sync
- `find_pending_records` - Query `sync_status='pending'` or `source_id IS NULL`
- `batch_push` - Group records in batches of 50
- `push_new_records` - POST to external API
- `push_updated_records` - PATCH to external API
- `push_deleted_records` - DELETE from external API

**Idempotency**: Always check `source_id` before creating

#### ConflictResolver

**Responsibility**: Detect and resolve concurrent modifications

**Key Methods**:
- `resolve` - Compare timestamps, apply last-write-wins
- `log_conflict` - Record in sync_logs for admin review
- `within_threshold?` - Check if timestamps within 1-second window

**Edge Cases**: If timestamps within 1s, flag for manual resolution

#### ErrorTracker

**Responsibility**: Log errors with grouping and fingerprinting

**Key Methods**:
- `track_error` - Log exception with context
- `generate_fingerprint` - Hash from class + message + top 3 frames
- `increment_occurrence` - Update existing error or create new
- `notify_admins` - Alert on critical errors

**Benefits**: Deduplicates similar errors, reduces noise

---

### 2. External API Client (`app/clients/external_api_client.rb`)

**Purpose**: HTTP client wrapper with resilience features

**Key Features**:

#### Retry Logic with Exponential Backoff
```ruby
def with_retry(attempts: 3)
  retries = 0
  begin
    yield
  rescue Faraday::TimeoutError, Faraday::ConnectionFailed => e
    retries += 1
    if retries < attempts
      sleep(5 ** retries)  # 5s, 25s
      retry
    else
      raise SyncError, "Failed after #{attempts} attempts"
    end
  end
end
```

#### Circuit Breaker Pattern
- Tracks consecutive failures
- Opens circuit after 5 failures
- Fails fast for 60 seconds
- Half-open state allows 1 test request

#### URL Mapping
Translates between local and external API conventions:
- Local: `/api/todolists/:id/todos`
- External: `/todolists/:id/todoitems`

#### Connection Pooling
```ruby
Faraday.new do |conn|
  conn.adapter :net_http_persistent, pool_size: 5
end
```

---

### 3. Background Workers (`app/workers/`)

**Purpose**: Asynchronous job processing via Sidekiq

#### SyncSchedulerWorker
- **Frequency**: Every 5 minutes (cron job)
- **Action**: Enqueue PullSyncWorker and PushSyncWorker
- **Config**: `config/sidekiq.yml`

#### PullSyncWorker
- **Responsibility**: Execute pull sync asynchronously
- **Retry**: 3 attempts with exponential backoff
- **Timeout**: 5 minutes

#### PushSyncWorker
- **Responsibility**: Execute push sync asynchronously
- **Retry**: 3 attempts with exponential backoff
- **Timeout**: 5 minutes

#### CleanupWorker
- **Frequency**: Daily at 2 AM
- **Action**: Hard delete soft-deleted records older than 90 days
- **Action**: Purge old sync_logs (retention: 30 days)

---

### 4. Data Models

#### TodoList
**Fields**:
- `id` - Primary key
- `name` - List name
- `source_id` - External API ID (for idempotency)
- `last_synced_at` - Last successful sync timestamp
- `sync_status` - Enum: `synced`, `pending`, `failed`
- `deleted_at` - Soft delete marker
- `created_at`, `updated_at`

**Associations**:
- `has_many :todo_items, dependent: :destroy`

**Scopes**:
- `pending_sync` - Records needing sync
- `not_deleted` - Exclude soft-deleted

#### TodoItem
**Fields**: Same as TodoList plus:
- `description` - Item description
- `completed` - Boolean status
- `todo_list_id` - Foreign key

#### SyncLog
**Purpose**: Audit trail of sync operations

**Fields**:
- `operation` - Enum: `pull`, `push`, `delete`
- `resource_type` - `TodoList` or `TodoItem`
- `resource_id` - Foreign key
- `status` - Enum: `success`, `failed`, `retrying`
- `error_message` - Text (if failed)
- `metadata` - JSONB (duration, batch size, etc.)

**Indexes**:
- `(created_at)` - Time-range queries
- `(status, created_at)` - Failure investigation

#### ErrorLog
**Purpose**: Custom error tracking

See `docs/ERROR_TRACKING.md` for details.

#### SyncMetadata
**Purpose**: Global sync state

**Fields**:
- `key` - String (e.g., `last_sync_at`, `circuit_breaker_state`)
- `value` - JSONB (flexible storage)

---

## Data Flow

### Pull Sync Flow

```
1. SyncSchedulerWorker (cron) → PullSyncWorker
2. PullSyncWorker → Orchestrator.perform
3. Orchestrator → CircuitBreaker.check
4. CircuitBreaker OK → PullService.call
5. PullService → ExternalAPIClient.get_todolists (with cache)
6. ExternalAPIClient → External API GET /todolists
7. External API → Return JSON array of lists + items
8. PullService → For each external list:
   a. Find local by source_id
   b. If not found → Create new local record
   c. If found && external newer → Update local (log conflict if local dirty)
   d. Recursively sync nested todo_items
9. PullService → Mark synced: update last_synced_at, sync_status='synced'
10. PullService → Log to sync_logs (success/failed, duration, count)
```

### Push Sync Flow

```
1. SyncSchedulerWorker (cron) → PushSyncWorker
2. PushSyncWorker → Orchestrator.perform
3. Orchestrator → CircuitBreaker.check
4. CircuitBreaker OK → PushService.call
5. PushService → Query local records where:
   - last_synced_at < updated_at OR
   - source_id IS NULL
6. PushService → Batch records into groups of 50
7. For each batch:
   a. New records (source_id IS NULL) → ExternalAPIClient.post
   b. Modified records → ExternalAPIClient.patch
   c. Deleted records (deleted_at NOT NULL) → ExternalAPIClient.delete
8. ExternalAPIClient → External API (POST/PATCH/DELETE)
9. On success:
   - Update source_id (for new records)
   - Update last_synced_at
   - Set sync_status='synced'
10. On failure:
   - Increment retry_count
   - Set sync_status='failed'
   - Log to error_logs
   - Re-queue for retry (exponential backoff)
11. PushService → Log to sync_logs (batch results)
```

---

## Architectural Patterns

### Service Object Pattern

**Why**: Keeps controllers thin, business logic testable and reusable

**Example**:
```ruby
# Instead of fat controller:
class SyncController < ApplicationController
  def trigger
    # ... 100 lines of sync logic ...
  end
end

# Use service object:
class SyncController < ApplicationController
  def trigger
    Sync::Orchestrator.new.perform
    render json: { status: 'started' }
  end
end
```

### Repository Pattern

**Why**: Abstracts data access, makes testing easier

**Example**:
```ruby
# app/repositories/todolist_repository.rb
class TodolistRepository
  def find_by_source_id(source_id)
    TodoList.find_by(source_id: source_id)
  end

  def pending_sync
    TodoList.where('last_synced_at < updated_at OR source_id IS NULL')
  end
end
```

### Command Pattern

**Why**: Sync operations are discrete, reversible commands

**Example**:
```ruby
# app/commands/sync/pull_command.rb
class Sync::PullCommand
  def execute
    # ... pull logic ...
  end

  def rollback
    # ... undo changes if needed ...
  end
end
```

### Circuit Breaker Pattern

**Why**: Prevents cascading failures when external API is down

See `app/services/circuit_breaker.rb`

---

## Technology Choices

### Why Rails?

- Mature ecosystem for API + admin dashboard
- Convention over configuration (rapid development)
- Strong community, extensive gems
- Job requirement (company uses Rails)

### Why PostgreSQL?

- Best-in-class relational database
- JSONB support for flexible metadata
- Full-text search (for error logs)
- Compatible with TimescaleDB extension

### Why Sidekiq?

- Industry standard for background jobs
- Fast (10k jobs/sec)
- Persistent queue (Redis)
- Web UI for monitoring
- Pro features for enterprise (retries, batches, cron)

### Why DaisyUI?

- Pre-built Tailwind components
- Responsive by default
- Accessible (WCAG 2.1 AA)
- Themeable
- Minimal JavaScript

### Why Hotwire/Turbo?

- Rails 7 default
- Real-time updates without React complexity
- Mobile-friendly (no full page reloads)
- Progressive enhancement

---

## Scalability Considerations

### Current Capacity

- **Tested**: 50k TodoLists, syncs in ~2 minutes
- **Memory**: Stable at ~200MB (no leaks)
- **Database**: All queries <100ms at 10k records

### Scaling Strategies

#### Horizontal Scaling (Multiple Workers)
- Shard sync jobs by TodoList ID
- Distributed locking (Redis) to prevent duplicate syncs
- Load balancing across workers

#### Database Optimization
- TimescaleDB for time-series logs (10-40x faster)
- Partitioning by date range
- Read replicas for analytics queries

#### Caching Strategy
- Redis cache for GET /todolists (2 min TTL)
- ETags for conditional requests
- Materialized views for dashboard metrics

#### API Optimization
- Batch operations (50 records/batch)
- Parallel processing (5 threads)
- Connection pooling

---

## Security Considerations

### Authentication

- **Local API**: None (assumed internal network)
- **External API**: None per spec
- **Admin Dashboard**: Add authentication before production (Devise)

### Input Validation

- ActiveRecord validations on all models
- Strong parameters in controllers
- JSON schema validation for imports

### SQL Injection Prevention

- ActiveRecord ORM (parameterized queries)
- Never use raw SQL with user input

### XSS Prevention

- Rails auto-escapes ERB templates
- Content Security Policy headers
- Sanitize user input in views

### CSRF Protection

- Rails built-in CSRF tokens
- Verify authenticity token on mutations

### Secrets Management

- Environment variables for config
- Never commit .env to git
- Use Rails credentials for production secrets

---

## Monitoring & Observability

### Logging

- **Structured JSON logs**: Easy parsing for log aggregators
- **Log Levels**: Debug, Info, Warn, Error, Fatal
- **Context**: Request ID, user ID, sync operation

### Metrics

- **Sync Success Rate**: % of successful syncs over time
- **Sync Duration**: p50, p95, p99 latencies
- **Error Rate**: Errors per hour/day
- **Queue Depth**: Sidekiq pending jobs

### Alerting

- **Critical Errors**: >10 errors in 5 minutes
- **Sync Failures**: >5 consecutive failures
- **Queue Buildup**: >100 pending jobs
- **Circuit Breaker**: When opened

### Tracing

- Request ID propagation through entire sync workflow
- Breadcrumbs for debugging (error tracker)
- Database query logs (explain analyze for slow queries)

---

## Further Reading

- `docs/SYNC_WORKFLOW.md` - Detailed sync implementation
- `docs/ERROR_TRACKING.md` - Custom error tracking design
- `docs/PERFORMANCE.md` - Optimization strategies
- `docs/TESTING.md` - Test strategy and coverage
