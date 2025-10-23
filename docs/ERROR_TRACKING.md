# Custom Error Tracking System

## Why Custom Solution?

Without knowledge of budget or infrastructure constraints, I implemented a self-contained error tracking system that provides core functionality while avoiding external dependencies.

**Migration Path**: Easy transition to Sentry/Rollbar when budget allows (see NOTES.txt "Areas for Improvement").

---

## Architecture

---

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

### Algorithm

**Example**:

---

## Usage

### In Application Code

### In Workers

### In Controllers

---

## ErrorTracker Service

---

## Admin Dashboard

### Browse Errors

### Error Details

### Mobile-Optimized

- Responsive table with horizontal scroll
- Touch-friendly action buttons (44px min)
- Bottom sheet for error details on mobile
- Swipe gestures (left = resolve, right = ignore)
- Pull-to-refresh for error list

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
- Error volume >10k/day (database performance impact)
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
- Development: 100-500 errors/day
- Production (healthy): 1k-5k errors/day
- Production (issues): 10k-50k errors/day

**Storage**:
- Average error: 2-5 KB (with backtrace + context)
- 1M errors: ~5 GB disk space

**Retention**:
- Keep recent errors (30 days): auto-delete older
- Archive critical errors (90 days)
- Aggregate old errors (keep counts, drop details)

### Query Optimization

### TimescaleDB Integration

For high-volume error tracking, consider TimescaleDB hypertables:

See `TIMESCALEDB_PROPOSAL.md` for detailed analysis.

**Benefits**:
- 10-40x faster time-range queries
- Automatic data retention (drop old chunks)
- 90% storage savings with compression

---

## Testing

### Unit Tests

### Integration Tests

---

## Further Reading

- `docs/ARCHITECTURE.md` - System design
- `docs/PERFORMANCE.md` - Optimization strategies
- `docs/TESTING.md` - Test coverage
- `TIMESCALEDB_PROPOSAL.md` - Time-series optimization
