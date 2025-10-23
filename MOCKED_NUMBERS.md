# Placeholder Variables Reference

This document lists all placeholder variables used across the documentation. These values should be populated with actual measurements once the system is implemented and tested.

---

## Test Coverage & Quality Metrics

| Variable | Description | Example Value |
|----------|-------------|---------------|
| `{{TEST_COVERAGE_PERCENTAGE}}` | Overall test coverage percentage | `96` |
| `{{UNIT_TEST_COUNT}}` | Number of unit tests | `248` |
| `{{INTEGRATION_TEST_COUNT}}` | Number of integration tests | `67` |
| `{{SYSTEM_TEST_COUNT}}` | Number of system tests | `23` |
| `{{PERFORMANCE_TEST_COUNT}}` | Number of performance tests | `12` |
| `{{TOTAL_TEST_COUNT}}` | Total number of all tests | `350` |
| `{{MINIMUM_COVERAGE_THRESHOLD_PERCENTAGE}}` | Minimum required coverage | `90` |

---

## Sync Configuration

| Variable | Description | Example Value |
|----------|-------------|---------------|
| `{{SYNC_FREQUENCY_MINUTES}}` | Sync interval in minutes | `5` |
| `{{BATCH_SIZE_RECORDS}}` | Records per batch operation | `50` |
| `{{SYNC_LOG_VOLUME_PER_DAY}}` | Daily sync log entries | `300` |

---

## Performance Benchmarks

| Variable | Description | Example Value |
|----------|-------------|---------------|
| `{{BENCHMARK_DATASET_SIZE_LISTS}}` | Test dataset TodoLists count | `500` |
| `{{BENCHMARK_DATASET_SIZE_ITEMS}}` | Test dataset TodoItems count | `5000` |
| `{{FULL_SYNC_DURATION_SECONDS}}` | Full bidirectional sync time | `12.3` |
| `{{CACHED_PULL_DURATION_SECONDS}}` | Cached pull sync time | `1.8` |
| `{{PUSH_SYNC_CHANGE_COUNT}}` | Changes in push benchmark | `100` |
| `{{PUSH_SYNC_DURATION_SECONDS}}` | Push sync time | `3.5` |
| `{{MEMORY_USAGE_MB}}` | Stable memory usage | `200` |

---

## Performance Targets

| Variable | Description | Example Value |
|----------|-------------|---------------|
| `{{FULL_SYNC_TARGET_SECONDS}}` | Target for full sync | `15` |
| `{{CACHED_PULL_TARGET_SECONDS}}` | Target for cached pull | `3` |
| `{{PUSH_SYNC_TARGET_SECONDS}}` | Target for push sync | `5` |
| `{{MEMORY_USAGE_TARGET_MB}}` | Target memory usage | `300` |
| `{{DATABASE_QUERY_TARGET_MS}}` | Target query latency | `100` |
| `{{DATABASE_QUERY_ACTUAL_MS}}` | Actual query latency | `50` |
| `{{API_RESPONSE_TARGET_MS}}` | Target API response time | `500` |
| `{{API_RESPONSE_ACTUAL_MS}}` | Actual API response time | `250` |

---

## Optimization Metrics

| Variable | Description | Example Value |
|----------|-------------|---------------|
| `{{API_CALL_REDUCTION_PERCENTAGE}}` | API call reduction via batching | `95` |
| `{{SYNC_API_LOAD_REDUCTION_PERCENTAGE}}` | Overall API load reduction | `95` |
| `{{CACHE_HIT_RATE_PERCENTAGE}}` | Cache effectiveness | `80` |
| `{{PARALLEL_SPEEDUP_FACTOR}}` | Speedup from parallelization | `3` |
| `{{PARALLEL_SPEEDUP_THRESHOLD_LISTS}}` | Dataset size for parallel benefit | `1000` |
| `{{CONNECTION_OVERHEAD_REDUCTION_PERCENTAGE}}` | Connection pooling savings | `70` |
| `{{DELTA_SYNC_PAYLOAD_REDUCTION_PERCENTAGE}}` | Payload reduction with delta sync | `90` |

---

## Conflict Resolution

| Variable | Description | Example Value |
|----------|-------------|---------------|
| `{{CONFLICT_RESOLUTION_COVERAGE_PERCENTAGE}}` | Use cases covered by LWW | `95` |
| `{{TARGET_CONFLICT_RATE_PERCENTAGE}}` | Expected conflict frequency | `5` |
| `{{CONFLICT_THRESHOLD_PERCENTAGE}}` | Threshold requiring advanced resolution | `20` |

---

## Capacity & Scaling

| Variable | Description | Example Value |
|----------|-------------|---------------|
| `{{TESTED_DATASET_SIZE_LISTS}}` | Load tested TodoLists count | `50` |
| `{{TESTED_SYNC_DURATION_MINUTES}}` | Sync time for tested dataset | `2` |
| `{{DATABASE_LOAD_TEST_RECORD_COUNT}}` | Records in DB load test | `10` |

---

## Monitoring & Alerts

| Variable | Description | Example Value |
|----------|-------------|---------------|
| `{{SYNC_DURATION_TARGET_SECONDS}}` | Alert threshold for sync duration | `15` |
| `{{SYNC_DURATION_RECORD_COUNT}}` | Record count for duration target | `1000` |
| `{{ERROR_RATE_ALERT_THRESHOLD_PER_HOUR}}` | Errors/hour before alert | `10` |
| `{{QUEUE_DEPTH_ALERT_THRESHOLD}}` | Pending jobs before alert | `100` |

---

## Availability & Uptime

| Variable | Description | Example Value |
|----------|-------------|---------------|
| `{{EXPECTED_UPTIME_PERCENTAGE}}` | Expected external API uptime | `99` |
| `{{MINIMUM_UPTIME_THRESHOLD_PERCENTAGE}}` | Minimum acceptable uptime | `95` |

---

## User Behavior Assumptions

| Variable | Description | Example Value |
|----------|-------------|---------------|
| `{{MOBILE_USAGE_PERCENTAGE}}` | Mobile admin access percentage | `50` |

---

## Error Tracking

| Variable | Description | Example Value |
|----------|-------------|---------------|
| `{{SENTRY_MIGRATION_THRESHOLD_ERRORS_PER_DAY}}` | Errors/day triggering Sentry migration | `10000` |
| `{{DEV_ERROR_VOLUME_PER_DAY}}` | Development error volume | `100-500` |
| `{{HEALTHY_ERROR_VOLUME_PER_DAY}}` | Healthy production error volume | `1000-5000` |
| `{{PROBLEMATIC_ERROR_VOLUME_PER_DAY}}` | Problematic production volume | `10000-50000` |
| `{{AVERAGE_ERROR_SIZE_KB}}` | Average error record size | `2-5` |
| `{{STORAGE_PER_MILLION_ERRORS_GB}}` | Storage for 1M errors | `5` |

---

## TimescaleDB Performance

| Variable | Description | Example Value |
|----------|-------------|---------------|
| `{{TIMESCALEDB_QUERY_SPEEDUP_FACTOR}}` | Query speed improvement range | `10-40` |
| `{{TIMESCALEDB_STORAGE_SAVINGS_PERCENTAGE}}` | Storage reduction percentage | `90` |
| `{{TIMESCALEDB_COMPRESSION_SAVINGS_PERCENTAGE}}` | Compression savings | `90` |
| `{{TIMESCALEDB_CONTINUOUS_AGGREGATE_MS}}` | Continuous aggregate query time | `5` |
| `{{TIMESCALEDB_ERROR_THRESHOLD_LOW}}` | Low error volume threshold | `10000` |
| `{{TIMESCALEDB_ERROR_THRESHOLD_HIGH}}` | High error volume threshold | `10000` |
| `{{TIMESCALEDB_MIN_VIABLE_VOLUME}}` | Minimum viable error volume | `100` |

---

## TimescaleDB Comparison Metrics

| Variable | Description | Example Value |
|----------|-------------|---------------|
| `{{POSTGRES_QUERY_24H_MS}}` | PostgreSQL 24h query time | `450` |
| `{{TIMESCALEDB_QUERY_24H_MS}}` | TimescaleDB 24h query time | `15` |
| `{{TIMESCALEDB_QUERY_24H_SPEEDUP}}` | 24h query speedup factor | `30` |
| `{{POSTGRES_AGGREGATE_MS}}` | PostgreSQL aggregate query time | `200` |
| `{{TIMESCALEDB_AGGREGATE_MS}}` | TimescaleDB aggregate query time | `5` |
| `{{TIMESCALEDB_AGGREGATE_SPEEDUP}}` | Aggregate query speedup factor | `40` |
| `{{POSTGRES_STORAGE_1M_MB}}` | PostgreSQL storage for 1M records | `800` |
| `{{TIMESCALEDB_STORAGE_1M_MB}}` | TimescaleDB storage for 1M records | `80` |
| `{{TIMESCALEDB_STORAGE_REDUCTION}}` | Storage reduction factor | `10` |

---

## TimescaleDB Implementation

| Variable | Description | Example Value |
|----------|-------------|---------------|
| `{{TIMESCALEDB_MIGRATION_DOWNTIME_MINUTES}}` | Migration downtime estimate | `5` |
| `{{TIMESCALEDB_IMPLEMENTATION_WEEKS}}` | Implementation timeline | `2-3` |

---

## Usage Instructions

### Finding All Placeholder Usages

```bash
# Search for all placeholder variables across documentation
grep -r "{{[A-Z_]*}}" NOTES.txt README.md docs/ TIMESCALEDB_PROPOSAL.md
```

### Replacing Placeholder Values

Once you have actual measurements, use a global find-and-replace:

```bash
# Example: Replace test coverage percentage
find . -name "*.md" -o -name "*.txt" | xargs sed -i 's/{{TEST_COVERAGE_PERCENTAGE}}/96.2/g'
```

Or maintain a configuration file:

```yaml
# config/metrics.yml
test_coverage_percentage: 96.2
unit_test_count: 248
full_sync_duration_seconds: 12.3
# ... etc
```

Then use a template processor to replace all values.

---

## Notes

- **Design Decisions vs Measurements**: Some values (like `SYNC_FREQUENCY_MINUTES=5`, `BATCH_SIZE_RECORDS=50`) are architectural choices, not measurements. These could remain as placeholders or be documented as final decisions.

- **Ranges**: Some variables represent ranges (e.g., `TIMESCALEDB_QUERY_SPEEDUP_FACTOR` = 10-40x). Consider whether to use the conservative estimate, optimistic estimate, or actual measured value.

- **Thresholds**: Alert thresholds and limits are tunable values that should be adjusted based on production experience.

- **Targets vs Actuals**: Distinguish between performance targets (what we aim for) and actuals (what we measured). Both are currently placeholders.
