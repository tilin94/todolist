# TimescaleDB Integration Proposal

**Author:** Agustin Jimenez
**Date:** 2025-01-22
**Context:** Performance Optimization for Time-Series Logging

---

## Problem Statement

The sync system generates high-volume time-series data:

- **sync_logs**: ~{{SYNC_LOG_VOLUME_PER_DAY}}+ events/day (sync every {{SYNC_FREQUENCY_MINUTES}} min × 2 records/sync)
- **error_logs**: Potentially thousands of events/day in production

Common query patterns are time-range based:
- "Show syncs from last 24 hours"
- "Error rate over last 7 days"
- "Success rate trends by hour"

As data grows to 100k+ records, query performance degrades despite proper
indexing. Manual retention cleanup becomes a maintenance burden.

---

## Proposed Solution

Convert `sync_logs` and `error_logs` to **TimescaleDB hypertables** for
optimized time-series storage and querying.

### Why TimescaleDB?

1. **Company Already Uses It** - Zero adoption risk, existing expertise
2. **Perfect Use Case** - Append-only time-series data with time-range queries
3. **PostgreSQL Native** - No new database, full ActiveRecord compatibility
4. **Automatic Partitioning** - Queries only scan relevant time chunks
5. **Built-in Retention** - No manual cleanup jobs needed

---

## Implementation Approach

### For `sync_logs` Table

```ruby
# Migration: Convert to hypertable
class ConvertSyncLogsToHypertable < ActiveRecord::Migration[7.1]
  def up
    execute <<-SQL
      SELECT create_hypertable('sync_logs', 'created_at',
        chunk_time_interval => INTERVAL '7 days'
      );
    SQL

    # Automatic compression for data older than 7 days
    execute <<-SQL
      ALTER TABLE sync_logs SET (
        timescaledb.compress,
        timescaledb.compress_segmentby = 'status,operation'
      );
      SELECT add_compression_policy('sync_logs', INTERVAL '7 days');
    SQL

    # Automatic retention (drop data older than 30 days)
    execute <<-SQL
      SELECT add_retention_policy('sync_logs', INTERVAL '30 days');
    SQL
  end
end
```

**No application code changes needed** - ActiveRecord queries work identically.

### For `error_logs` Table

Two options based on error volume:

**Option A: If <{{TIMESCALEDB_ERROR_THRESHOLD_LOW}}/day** - Simple append-only hypertable

**Option B: If >{{TIMESCALEDB_ERROR_THRESHOLD_HIGH}}/day** - Hybrid approach:
- `error_events` hypertable (raw events, compressed)
- `error_summaries` regular table (fingerprint aggregates, updateable)

Recommendation: Start with Option A, migrate to B if volume increases.

---

## Expected Benefits

| Metric | Current (PostgreSQL) | With TimescaleDB | Improvement |
|--------|---------------------|------------------|-------------|
| Recent queries (24h) | ~{{POSTGRES_QUERY_24H_MS}}ms | ~{{TIMESCALEDB_QUERY_24H_MS}}ms | **{{TIMESCALEDB_QUERY_24H_SPEEDUP}}x faster** |
| Dashboard aggregates | ~{{POSTGRES_AGGREGATE_MS}}ms | <{{TIMESCALEDB_AGGREGATE_MS}}ms | **{{TIMESCALEDB_AGGREGATE_SPEEDUP}}x faster** |
| Storage (1M records) | {{POSTGRES_STORAGE_1M_MB}} MB | ~{{TIMESCALEDB_STORAGE_1M_MB}} MB | **{{TIMESCALEDB_STORAGE_REDUCTION}}x smaller** |
| Retention cleanup | Manual DELETE | Automatic | **Zero overhead** |

### Performance Gains

- **Chunk Exclusion**: Queries with time ranges only scan relevant chunks
- **Compression**: {{TIMESCALEDB_COMPRESSION_SAVINGS_PERCENTAGE}}%+ storage savings for historical data (hot data uncompressed)
- **Continuous Aggregates**: Pre-computed hourly/daily stats for instant dashboards

```sql
-- Example: Pre-computed metrics for dashboard
CREATE MATERIALIZED VIEW sync_stats_hourly
WITH (timescaledb.continuous) AS
SELECT
  time_bucket('1 hour', created_at) AS hour,
  operation,
  status,
  COUNT(*) as count,
  AVG((metadata->>'duration_ms')::float) as avg_duration
FROM sync_logs
GROUP BY hour, operation, status;
```

Dashboard queries become instant (<{{TIMESCALEDB_CONTINUOUS_AGGREGATE_MS}}ms) instead of scanning thousands of rows.

---

## Trade-Offs

### Advantages ✅

- **Performance**: {{TIMESCALEDB_QUERY_SPEEDUP_FACTOR}}x faster for time-range queries
- **Storage**: {{TIMESCALEDB_STORAGE_SAVINGS_PERCENTAGE}}%+ reduction with compression
- **Maintenance**: Automatic retention, no manual cleanup
- **Scalability**: Handles millions of records without degradation
- **Low Risk**: Company already uses TimescaleDB

### Considerations ⚠️

- **Updates Limited**: Can't update records in compressed chunks (not needed for logs)
- **Learning Curve**: Team needs to understand chunks, compression, continuous aggregates
- **Migration**: Requires downtime to convert existing tables (~{{TIMESCALEDB_MIGRATION_DOWNTIME_MINUTES}} min for small datasets)

### When NOT to Use

- Error volume <{{TIMESCALEDB_MIN_VIABLE_VOLUME}}/day (standard indexes sufficient)
- Frequent updates to historical records (conflicts with compression)
- Team has no PostgreSQL/TimescaleDB experience (not applicable here)


---

## Recommendation

**IMPLEMENT** TimescaleDB integration for both `sync_logs` and `error_logs`.

**Rationale**:
- Company already has TimescaleDB in stack (zero adoption risk)
- Perfect use case (time-series logs with time-range queries)
- Significant performance and storage benefits ({{TIMESCALEDB_QUERY_SPEEDUP_FACTOR}}x improvements)
- Low implementation cost (~{{TIMESCALEDB_IMPLEMENTATION_WEEKS}} weeks)
- Automatic maintenance (retention policies eliminate cleanup jobs)

**Next Steps**:
1. Get stakeholder approval for {{TIMESCALEDB_IMPLEMENTATION_WEEKS}}-week timeline
2. Schedule staging migration
3. Coordinate production deployment window with DevOps
4. Create rollback plan (documented in migration)

---

**Questions or Concerns?**
Happy to discuss implementation details or adjust approach based on specific requirements.
