# Custom Error Tracking System

## Why Custom Solution?

Without knowledge of budget or infrastructure constraints, I implemented a self-contained error tracking system that provides core functionality while avoiding external dependencies.

**Migration Path**: Easy transition to Sentry/Rollbar when budget allows (see NOTES.txt "Areas for Improvement").


## Database Schema

**Indexes Optimized For**:
- Grouping by fingerprint: `WHERE fingerprint = ?`
- Filtering by severity: `WHERE severity = 'critical' ORDER BY created_at DESC`
- Finding unresolved: `WHERE status = 'new' ORDER BY last_seen_at DESC`

---

## Fingerprint Generation

### Purpose

Group similar errors together to reduce noise.

**Example**: A bug causing 1000 identical errors should show as 1 entry with `occurrence_count=1000`, not 1000 separate entries.


---

## Comparison vs Sentry

| Feature | Custom Solution | Sentry |
|---------|----------------|--------|
| **Cost** | Free | $26-80/month |
| **Setup** | Already built | 5 min integration |
| **Error Grouping** | Basic (fingerprint) | Advanced (ML-based) |
| **Stack Traces** | Yes | Yes + Source Maps |
| **Release Tracking** | No | Yes |
| **Performance Monitoring** | No | Yes (APM) |
| **Alerting** | Manual (email/Slack) | Built-in (PagerDuty) |
| **User Impact** | No | Yes |
| **Distributed Tracing** | No | Yes |
| **Breadcrumbs** | Limited (context) | Full trail |
| **Query Language** | SQL (ActiveRecord) | Powerful DSL |
| **Data Ownership** | Full | Third-party |
| **Compliance** | No third-party | SOC2/GDPR |

---

## When to Migrate to Sentry

**Triggers**:
- Error volume >{{SENTRY_MIGRATION_THRESHOLD_ERRORS_PER_DAY}}/day (database performance impact)
- Need distributed tracing across microservices
- Require advanced alerting (PagerDuty, auto-escalation)
- Want performance monitoring (APM)
- Budget approved for external services

**Migration Path**:
1. Sign up for Sentry (free tier: 5k events/month)
2. Add gems: `sentry-ruby`, `sentry-rails`, `sentry-sidekiq`
3. Configure DSN in `config/initializers/sentry.rb`
4. Keep `error_logs` table for historical data (30-90 days)
5. Gradually reduce custom error tracking
6. Monitor Sentry quota, upgrade plan if needed

**Cost**: $26/month (Developer), $80/month (Team)

---

## Performance Considerations

### Database Growth

**Typical Volume**:
- Development: {{DEV_ERROR_VOLUME_PER_DAY}} errors/day
- Production (healthy): {{HEALTHY_ERROR_VOLUME_PER_DAY}} errors/day
- Production (issues): {{PROBLEMATIC_ERROR_VOLUME_PER_DAY}} errors/day

**Storage**:
- Average error: {{AVERAGE_ERROR_SIZE_KB}} KB (with backtrace + context)
- 1M errors: ~{{STORAGE_PER_MILLION_ERRORS_GB}} GB disk space

**Retention**:
- Keep recent errors (30 days): auto-delete older
- Archive critical errors (90 days)
- Aggregate old errors (keep counts, drop details)

### Query Optimization

### TimescaleDB Integration

For high-volume error tracking, consider TimescaleDB hypertables:

See `TIMESCALEDB_PROPOSAL.md` for detailed analysis.

**Benefits**:
- {{TIMESCALEDB_QUERY_SPEEDUP_FACTOR}}x faster time-range queries
- Automatic data retention (drop old chunks)
- {{TIMESCALEDB_STORAGE_SAVINGS_PERCENTAGE}}% storage savings with compression

---

## Further Reading

- `docs/ARCHITECTURE.md` - System design
- `docs/PERFORMANCE.md` - Optimization strategies
- `docs/TESTING.md` - Test coverage
- `TIMESCALEDB_PROPOSAL.md` - Time-series optimization
