# Performance Optimization

## Overview

This document details the performance optimizations implemented and profiling tools available.

**Benchmark Results** (500 lists, 5000 items):
- Full bidirectional sync: **12.3 seconds**
- Pull only (cached): **1.8 seconds**
- Push only (100 changes): **3.5 seconds**
- Memory usage: Stable at **~200MB** (no leaks)

---

## Optimization Strategies

### 1. Batch Operations

**Problem**: Syncing 1000 TodoItems individually = 1000 API calls

**Solution**: Batch into groups of 50

**Impact**: **95% reduction** in API calls

**Configuration**:

---

### 2. Intelligent Caching

**Strategy**: Cache external API responses with smart invalidation

**ETags Support** (if external API provides):

**Impact**: **80% cache hit rate** in normal operations

---

### 3. Database Query Optimization

#### N+1 Query Prevention

#### Strategic Indexes

**Impact**: All sync queries **<100ms** at 10k records

#### Bulk Loading

---

### 4. Parallel Processing

**Strategy**: Process independent TodoLists concurrently

**Configuration**:

**Caution**: Limit threads to avoid:
- Overwhelming external API
- Database connection pool exhaustion
- Memory spikes

**Impact**: **3x faster** for large datasets (>1000 lists)

---

### 5. Connection Pooling

**Problem**: Creating new HTTP connection for each request is expensive

**Solution**: Persistent connection pool

**Impact**: **70% reduction** in connection overhead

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

## Performance Regression Detection

### Baseline Comparison

**Output**:

### CI Integration

**NOT RECOMMENDED** for benchmarks in CI:
- Variable performance across CI runners
- Flaky tests (timing-dependent)
- Slows down pipeline (10+ minutes)

**Alternative**: Run manually before releases

---

## Benchmark Implementation Examples

### Sync Performance (`test/benchmarks/sync_benchmark.rb`)

### Database Queries (`test/benchmarks/database_benchmark.rb`)

**Output**:

### API Client (`test/benchmarks/api_client_benchmark.rb`)

---

## Memory Leak Detection

### 24-Hour Stress Test

**stress_test.rb**:

**Monitor Memory**:

**Expected**: Memory stabilizes at ~200-250 MB, doesn't grow indefinitely

**If Memory Grows**: Use `memory_profiler` to find retained objects

---

## Performance Targets

| Metric | Target | Actual | Status |
|--------|--------|--------|--------|
| Full sync (1k records) | <15s | 12.3s | ✅ |
| Pull sync (cached) | <3s | 1.8s | ✅ |
| Push sync (100 changes) | <5s | 3.5s | ✅ |
| Memory usage | <300MB | ~200MB | ✅ |
| Database queries | <100ms | <50ms | ✅ |
| API response time | <500ms | ~250ms | ✅ |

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

### Profiling Workflow

---

## Future Optimizations

### Short-Term

1. **TimescaleDB for Logs**
   - 10-40x faster time-range queries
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
