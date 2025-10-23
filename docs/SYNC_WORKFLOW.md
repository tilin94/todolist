# Sync Workflow Implementation

## Bidirectional Synchronization Strategy

This document details the implementation of bidirectional sync between local and external Todo APIs.

---

## Core Challenge

**Problem**: Two independent systems (local + external) must stay consistent without real-time coordination.

**Solution**: Eventual consistency via periodic polling with conflict resolution.

---

## Sync Cycle (every 5 minutes)

Every 5 Minutes

---

## Pull Sync Implementation

### Step 1: Fetch External Data

**Optimizations**:
- 2-minute cache to reduce API calls
- ETags for conditional requests (if supported)
- Timeout: 5s connect, 30s read

### Step 2: Process Each External TodoList

### Step 3: Conflict Detection

**Conflict Conditions**:
- External updated: `external.updated_at > local.last_synced_at`
- Local updated: `local.updated_at > local.last_synced_at`
- Both true = CONFLICT

**Resolution**: Last-write-wins (compare timestamps)

### Step 4: Recursive Item Sync

---

## Push Sync Implementation

### Step 1: Find Pending Records

**Pending Conditions**:
- Never synced: `last_synced_at IS NULL`
- Modified since last sync: `last_synced_at < updated_at`
- Previous sync failed: `sync_status = 'failed'`

### Step 2: Batch Operations

**Why Batch?**
- Reduces API calls (1 request per 50 records instead of 50)
- Better error isolation (batch failure doesn't block all)
- Network efficiency

### Step 3: Push New Records

**Idempotency Key**: `source_id`

Before creating, always check:

### Step 4: Push Updated Records

### Step 5: Push Deletions

**Deletion Flow**:
1. User deletes locally → Set `deleted_at` timestamp (soft delete)
2. Next push sync → Send DELETE to external API (hard delete there)
3. Cleanup job (daily) → Hard delete local record after 90 days

---

## Conflict Resolution

1. **Last-Write-Wins Strategy**
2. **Concurrent Modifications management**

**Scenario**: User A modifies locally at 10:00:00, User B modifies externally at 10:00:00.5

**Resolution**:
- Time difference: 0.5s < 1s threshold
- Log as conflict for manual review
- Apply external changes (default behavior)
- Admin can review in dashboard and manually resolve if needed

---

## Idempotency Guarantees

**Problem**: Network Failure Mid-Operation
**Solution**: Always Check source_id
**Key**: `find_or_initialize_by(source_id: ...)` prevents duplicates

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

### Partial Failure Strategy

**Result**: One failure doesn't block entire sync

---

## Monitoring Points

### Key Metrics

1. **Sync Success Rate**: `successful_syncs / total_syncs * 100`
2. **Sync Duration**: p50, p95, p99 (target: <{{SYNC_DURATION_TARGET_SECONDS}}s for {{SYNC_DURATION_RECORD_COUNT}} records)
3. **Conflict Rate**: `conflicts / total_records * 100` (target: <{{TARGET_CONFLICT_RATE_PERCENTAGE}}%)
4. **Error Rate**: `errors_per_hour` (alert if >{{ERROR_RATE_ALERT_THRESHOLD_PER_HOUR}})
5. **Queue Depth**: `pending_jobs` (alert if >{{QUEUE_DEPTH_ALERT_THRESHOLD}})

### Logging Example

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
