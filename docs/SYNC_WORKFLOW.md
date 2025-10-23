# Sync Workflow Implementation

## Bidirectional Synchronization Strategy

This document details the implementation of bidirectional sync between local and external Todo APIs.

---

## Core Challenge

**Problem**: Two independent systems (local + external) must stay consistent without real-time coordination.

**Solution**: Eventual consistency via periodic polling with conflict resolution.

---

## Sync Cycle

### Every 5 Minutes

```
1. Pull Sync (External → Local)
   - Fetch all from external API
   - Create missing local records
   - Update stale local records
   - Detect conflicts

2. Push Sync (Local → External)
   - Find local changes since last sync
   - Batch and send to external API
   - Update source_id for new records
   - Propagate deletions

3. Cleanup (Background)
   - Hard delete old soft-deleted records (daily)
   - Purge old sync logs (daily)
```

---

## Pull Sync Implementation

### Step 1: Fetch External Data

```ruby
# app/services/sync/pull_service.rb
def fetch_external_todolists
  Rails.cache.fetch("external_todolists", expires_in: 2.minutes) do
    external_api_client.get_todolists
  end
rescue => e
  ErrorTracker.track_error(e, context: { operation: 'pull' })
  raise
end
```

**Optimizations**:
- 2-minute cache to reduce API calls
- ETags for conditional requests (if supported)
- Timeout: 5s connect, 30s read

### Step 2: Process Each External TodoList

```ruby
external_todolists.each do |external_list|
  # Find existing local record by source_id
  local_list = TodoList.find_by(source_id: external_list[:id])

  if local_list.nil?
    # New record: create locally
    create_local_todolist(external_list)
  elsif external_newer?(external_list, local_list)
    # External is newer: update local
    if local_dirty?(local_list)
      # Both sides modified: CONFLICT
      ConflictResolver.new.log_conflict(local_list, external_list)
    end
    update_local_todolist(local_list, external_list)
  end

  # Recursively sync nested items
  sync_todoitems(local_list, external_list[:items])

  # Mark as synced
  local_list.update!(last_synced_at: Time.current, sync_status: 'synced')
end
```

### Step 3: Conflict Detection

```ruby
def external_newer?(external, local)
  external[:updated_at] > local.updated_at
end

def local_dirty?(local)
  local.updated_at > local.last_synced_at
end
```

**Conflict Conditions**:
- External updated: `external.updated_at > local.last_synced_at`
- Local updated: `local.updated_at > local.last_synced_at`
- Both true = CONFLICT

**Resolution**: Last-write-wins (compare timestamps)

### Step 4: Recursive Item Sync

```ruby
def sync_todoitems(todo_list, external_items)
  external_items.each do |external_item|
    local_item = todo_list.todo_items.find_by(source_id: external_item[:id])

    if local_item.nil?
      create_local_todoitem(todo_list, external_item)
    elsif external_item[:updated_at] > local_item.updated_at
      update_local_todoitem(local_item, external_item)
    end

    local_item.update!(last_synced_at: Time.current, sync_status: 'synced')
  end
end
```

---

## Push Sync Implementation

### Step 1: Find Pending Records

```ruby
# app/services/sync/push_service.rb
def find_pending_records
  TodoList.where(
    '(last_synced_at < updated_at OR last_synced_at IS NULL) AND deleted_at IS NULL'
  ).or(
    TodoList.where(sync_status: 'failed')
  )
end
```

**Pending Conditions**:
- Never synced: `last_synced_at IS NULL`
- Modified since last sync: `last_synced_at < updated_at`
- Previous sync failed: `sync_status = 'failed'`

### Step 2: Batch Operations

```ruby
def batch_push(records)
  records.in_groups_of(50, false) do |batch|
    push_batch(batch)
  end
end
```

**Why Batch?**
- Reduces API calls (1 request per 50 records instead of 50)
- Better error isolation (batch failure doesn't block all)
- Network efficiency

### Step 3: Push New Records

```ruby
def push_new_records(batch)
  new_records = batch.select { |r| r.source_id.nil? }

  new_records.each do |record|
    response = external_api_client.create_todolist(
      name: record.name,
      items: record.todo_items.map do |item|
        { description: item.description, completed: item.completed }
      end
    )

    # CRITICAL: Store external ID for idempotency
    record.update!(
      source_id: response[:id],
      last_synced_at: Time.current,
      sync_status: 'synced'
    )
  rescue => e
    record.update!(sync_status: 'failed', retry_count: record.retry_count + 1)
    ErrorTracker.track_error(e, context: { todolist_id: record.id })
  end
end
```

**Idempotency Key**: `source_id`

Before creating, always check:
```ruby
return if TodoList.exists?(source_id: external_id)
```

### Step 4: Push Updated Records

```ruby
def push_updated_records(batch)
  updated_records = batch.select { |r| r.source_id.present? }

  updated_records.each do |record|
    external_api_client.update_todolist(
      id: record.source_id,
      name: record.name
    )

    record.update!(last_synced_at: Time.current, sync_status: 'synced')
  rescue => e
    record.update!(sync_status: 'failed')
    ErrorTracker.track_error(e, context: { todolist_id: record.id })
  end
end
```

### Step 5: Push Deletions

```ruby
def push_deleted_records
  deleted_records = TodoList.where.not(deleted_at: nil)
                            .where.not(source_id: nil)

  deleted_records.each do |record|
    external_api_client.delete_todolist(id: record.source_id)

    # Mark for hard delete cleanup (runs daily)
    record.update!(sync_status: 'synced')
  rescue => e
    ErrorTracker.track_error(e, context: { todolist_id: record.id })
  end
end
```

**Deletion Flow**:
1. User deletes locally → Set `deleted_at` timestamp (soft delete)
2. Next push sync → Send DELETE to external API (hard delete there)
3. Cleanup job (daily) → Hard delete local record after 90 days

---

## Conflict Resolution

### Last-Write-Wins Strategy

```ruby
# app/services/conflict_resolver.rb
class ConflictResolver
  CONFLICT_THRESHOLD = 1.second

  def resolve(local, external)
    time_diff = (external.updated_at - local.updated_at).abs

    if time_diff < CONFLICT_THRESHOLD
      # Too close to call: flag for manual review
      log_conflict(local, external, reason: 'timestamp_within_threshold')
      # Default: use external (fresher source)
      apply_external_changes(local, external)
    elsif external.updated_at > local.updated_at
      # External is newer: update local
      apply_external_changes(local, external)
    else
      # Local is newer: will be pushed to external on next push sync
      log_conflict(local, external, reason: 'local_newer')
    end
  end

  def log_conflict(local, external, reason:)
    SyncLog.create!(
      operation: 'conflict',
      resource_type: local.class.name,
      resource_id: local.id,
      status: 'warning',
      metadata: {
        reason: reason,
        local_updated_at: local.updated_at,
        external_updated_at: external.updated_at,
        time_diff_seconds: (external.updated_at - local.updated_at).abs
      }
    )
  end
end
```

### Edge Case: Concurrent Modifications

**Scenario**: User A modifies locally at 10:00:00, User B modifies externally at 10:00:00.5

**Resolution**:
- Time difference: 0.5s < 1s threshold
- Log as conflict for manual review
- Apply external changes (default behavior)
- Admin can review in dashboard and manually resolve if needed

---

## Idempotency Guarantees

### Problem: Network Failure Mid-Operation

```
1. Create TodoList on external API → Success, ID=123
2. Network fails before local source_id update
3. Retry sync
4. Create TodoList again → Duplicate!
```

### Solution: Always Check source_id

```ruby
def create_or_update_local(external_todolist)
  local_list = TodoList.find_or_initialize_by(source_id: external_todolist[:id])

  if local_list.new_record?
    local_list.assign_attributes(
      name: external_todolist[:name],
      source_id: external_todolist[:id],
      last_synced_at: Time.current
    )
    local_list.save!
  elsif external_todolist[:updated_at] > local_list.updated_at
    local_list.update!(
      name: external_todolist[:name],
      last_synced_at: Time.current
    )
  end
end
```

**Key**: `find_or_initialize_by(source_id: ...)` prevents duplicates

---

## API URL Mapping

### Challenge

Local API:
```
POST /api/todolists/:id/todos
```

External API:
```
POST /todolists/:id/todoitems
```

### Solution: Client Abstraction

```ruby
# app/clients/external_api_client.rb
class ExternalApiClient
  BASE_PATH = '/todolists'

  def create_todoitem(todolist_id:, description:, completed:)
    # Map local 'todos' to external 'todoitems'
    path = "#{BASE_PATH}/#{todolist_id}/todoitems"

    response = connection.post(path) do |req|
      req.headers['Content-Type'] = 'application/json'
      req.body = { description: description, completed: completed }.to_json
    end

    JSON.parse(response.body, symbolize_names: true)
  end
end
```

---

## Performance Optimizations

### 1. Eager Loading (N+1 Prevention)

```ruby
# BAD: N+1 queries
todolists.each do |list|
  list.todo_items.each do |item|  # Query for each list
    sync_item(item)
  end
end

# GOOD: Single query
todolists.includes(:todo_items).each do |list|
  list.todo_items.each do |item|
    sync_item(item)
  end
end
```

### 2. Batch Loading

```ruby
# BAD: 100 individual queries
todolists.each do |list|
  TodoList.find(list.id)  # 100 queries
end

# GOOD: Single query
TodoList.where(id: todolist_ids).index_by(&:id)
```

### 3. Parallel Processing

```ruby
require 'parallel'

Parallel.map(todolists, in_threads: 5) do |list|
  PushService.new(list).call
end
```

**Caution**: Limit concurrency to avoid overwhelming external API

### 4. Database Indexes

```ruby
# Essential indexes for sync queries
add_index :todo_lists, :source_id, unique: true
add_index :todo_lists, [:sync_status, :updated_at]
add_index :todo_lists, :deleted_at, where: 'deleted_at IS NOT NULL'
add_index :sync_logs, [:created_at, :status]
```

---

## Error Handling

### Transient vs Permanent Errors

**Transient** (Retry):
- Network timeouts
- 5xx server errors
- Rate limit errors (429)

**Permanent** (Don't Retry):
- 4xx client errors (except 429)
- Invalid data errors
- Authentication failures

```ruby
def retriable_error?(exception)
  case exception
  when Faraday::TimeoutError, Faraday::ConnectionFailed
    true
  when Faraday::ClientError
    exception.response[:status] == 429  # Rate limit
  else
    false
  end
end
```

### Partial Failure Strategy

```ruby
def sync_batch(todolists)
  todolists.each do |list|
    ActiveRecord::Base.transaction do
      sync_todolist(list)
    end
  rescue => e
    # Log error but continue with next list
    ErrorTracker.track_error(e, context: { todolist_id: list.id })
    next
  end
end
```

**Result**: One failure doesn't block entire sync

---

## Monitoring Points

### Key Metrics

1. **Sync Success Rate**: `successful_syncs / total_syncs * 100`
2. **Sync Duration**: p50, p95, p99 (target: <15s for 1000 records)
3. **Conflict Rate**: `conflicts / total_records * 100` (target: <5%)
4. **Error Rate**: `errors_per_hour` (alert if >10)
5. **Queue Depth**: `pending_jobs` (alert if >100)

### Logging Example

```ruby
Rails.logger.info({
  event: 'pull_sync_completed',
  duration_ms: 1234,
  records_fetched: 156,
  records_created: 12,
  records_updated: 8,
  conflicts: 2,
  errors: 0
}.to_json)
```

---

## Testing Strategy

See `docs/TESTING.md` for comprehensive test coverage details.

**Key Test Scenarios**:
- Pull creates new local records
- Pull updates stale local records
- Pull detects conflicts
- Push creates new external records
- Push updates modified records
- Push deletes soft-deleted records
- Network failure mid-sync
- Duplicate prevention via source_id
- Batch operations
- Retry logic

---

## Further Reading

- `docs/ARCHITECTURE.md` - System design overview
- `docs/ERROR_TRACKING.md` - Custom error tracking
- `docs/PERFORMANCE.md` - Optimization deep-dive
- `docs/TESTING.md` - Test strategy
