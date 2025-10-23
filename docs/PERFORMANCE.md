# Performance Optimization

## Overview

This document details the performance optimizations implemented and profiling tools available.

**Benchmark Results** ({{BENCHMARK_DATASET_SIZE_LISTS}} lists, {{BENCHMARK_DATASET_SIZE_ITEMS}} items):
- Full bidirectional sync: **{{FULL_SYNC_DURATION_SECONDS}} seconds**
- Pull only (cached): **{{CACHED_PULL_DURATION_SECONDS}} seconds**
- Push only ({{PUSH_SYNC_CHANGE_COUNT}} changes): **{{PUSH_SYNC_DURATION_SECONDS}} seconds**
- Memory usage: Stable at **{{MEMORY_USAGE_MB}}MB** (no leaks)

---

## Optimization Strategies

### 1. Batch Operations

**Problem**: Syncing 1000 TodoItems individually = 1000 API calls
**Solution**: Batch into groups of {{BATCH_SIZE_RECORDS}}
**Impact**: **{{API_CALL_REDUCTION_PERCENTAGE}}% reduction** in API calls

---

### 2. Intelligent Caching

**Strategy**: Cache external API responses with smart invalidation
**ETags Support** (if external API provides):
**Impact**: **{{CACHE_HIT_RATE_PERCENTAGE}}% cache hit rate** in normal operations


---

### 4. Parallel Processing

**Strategy**: Process independent TodoLists concurrently

**Caution**: Limit threads to avoid:
- Overwhelming external API
- Database connection pool exhaustion
- Memory spikes

**Impact**: **{{PARALLEL_SPEEDUP_FACTOR}}x faster** for large datasets (>{{PARALLEL_SPEEDUP_THRESHOLD_LISTS}} lists)

---

### 5. Connection Pooling

**Problem**: Creating new HTTP connection for each request is expensive

**Solution**: Persistent connection pool

**Impact**: **{{CONNECTION_OVERHEAD_REDUCTION_PERCENTAGE}}% reduction** in connection overhead

---

## Profiling Tools

### 1. Benchmark Suite

**Location**: `test/benchmarks/`

**Available Benchmarks**:

**Example Output**:

### 2. CPU Profiling (stackprof)

**Generate Flamegraph**:

**Output**: `tmp/profiles/sync_stackprof_TIMESTAMP.dump`

**View**:

**Interpretation**:
- Wide bars = function called frequently
- Tall bars = deep call stack
- Look for unexpected wide bars (optimization opportunities)

### 3. Memory Profiling (memory_profiler)

**Generate Report**:

**Output**: `tmp/profiles/memory_report_TIMESTAMP.txt`

**Example Output**:

**Look For**:
- Unexpected large allocations
- Memory leaks (retained objects)
- String allocations (can often be optimized)

### 4. Request Profiling (rack-mini-profiler)

**Development Only**:

**Shows**:
- SQL queries with duration
- Template rendering time
- Memory allocations per request
- N+1 query detection

---

## Performance Targets

| Metric | Target | Actual | Status |
|--------|--------|--------|--------|
| Full sync (1k records) | <{{FULL_SYNC_TARGET_SECONDS}}s | {{FULL_SYNC_DURATION_SECONDS}}s | ✅ |
| Pull sync (cached) | <{{CACHED_PULL_TARGET_SECONDS}}s | {{CACHED_PULL_DURATION_SECONDS}}s | ✅ |
| Push sync ({{PUSH_SYNC_CHANGE_COUNT}} changes) | <{{PUSH_SYNC_TARGET_SECONDS}}s | {{PUSH_SYNC_DURATION_SECONDS}}s | ✅ |
| Memory usage | <{{MEMORY_USAGE_TARGET_MB}}MB | {{MEMORY_USAGE_MB}}MB | ✅ |
| Database queries | <{{DATABASE_QUERY_TARGET_MS}}ms | <{{DATABASE_QUERY_ACTUAL_MS}}ms | ✅ |
| API response time | <{{API_RESPONSE_TARGET_MS}}ms | ~{{API_RESPONSE_ACTUAL_MS}}ms | ✅ |

---

## Bottleneck Identification

### Common Bottlenecks

1. **External API Latency**
   - **Symptom**: Sync time scales linearly with record count
   - **Solution**: Batching, parallel requests (if API supports)

2. **N+1 Queries**
   - **Symptom**: Hundreds of small DB queries
   - **Solution**: Eager loading (`includes`, `preload`)

3. **Memory Allocations**
   - **Symptom**: Slow garbage collection
   - **Solution**: Reduce object creation, reuse objects

4. **Serialization Overhead**
   - **Symptom**: High CPU in JSON parsing
   - **Solution**: Use `Oj` gem (faster JSON parser)

---

## Future Optimizations

### Short-Term

1. **TimescaleDB for Logs**
   - {{TIMESCALEDB_QUERY_SPEEDUP_FACTOR}}x faster time-range queries
   - See `TIMESCALEDB_PROPOSAL.md`

2. **Materialized Views for Dashboard**
   - Pre-compute metrics (success rate, error count)
   - Refresh hourly instead of on each request

3. **Background Job Prioritization**
   - High priority: Sync failures (retry immediately)
   - Low priority: Cleanup jobs (run during off-peak)

### Long-Term

4. **Read Replicas**
   - Offload analytics queries to replica
   - Reduce load on primary database

5. **CDN for Static Assets**
   - Faster admin dashboard loading
   - Especially for mobile users

6. **Horizontal Scaling**
   - Shard sync jobs by TodoList ID
   - Multiple Sidekiq workers across servers

---

## Further Reading

- `docs/ARCHITECTURE.md` - System design
- `docs/SYNC_WORKFLOW.md` - Sync implementation
- `docs/TESTING.md` - Test coverage
- `TIMESCALEDB_PROPOSAL.md` - Database optimization
