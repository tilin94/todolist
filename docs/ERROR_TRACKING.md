# Custom Error Tracking System

## Why Custom Solution?

Without knowledge of budget or infrastructure constraints, I implemented a self-contained error tracking system that provides core functionality while avoiding external dependencies.

**Migration Path**: Easy transition to Sentry/Rollbar when budget allows (see NOTES.txt "Areas for Improvement").

---

## Architecture

```
┌─────────────────┐
│ Application     │
│  (Rails)        │
└────────┬────────┘
         │ Exception occurs
         ▼
┌─────────────────────────────┐
│  ErrorTracker Service       │
│  • Generate fingerprint     │
│  • Find or create ErrorLog  │
│  • Increment occurrence     │
│  • Update timestamps        │
└────────┬────────────────────┘
         │
         ▼
┌─────────────────────────────┐
│  ErrorLog Model (DB)        │
│  • fingerprint (indexed)    │
│  • error_class             │
│  • error_message           │
│  • backtrace (JSONB)       │
│  • context (JSONB)         │
│  • occurrence_count        │
│  • severity, status        │
│  • first/last_seen_at      │
└────────┬────────────────────┘
         │
         ▼
┌─────────────────────────────┐
│  Admin UI (Dashboard)       │
│  • Browse by severity       │
│  • Search by fingerprint    │
│  • View stack traces        │
│  • Mark as resolved         │
└─────────────────────────────┘
```

---

## Database Schema

```ruby
create_table :error_logs do |t|
  t.string :fingerprint, null: false, index: true
  t.string :error_class, null: false
  t.text :error_message
  t.jsonb :backtrace, default: []
  t.jsonb :context, default: {}
  t.string :severity, default: 'medium'
  t.string :status, default: 'new'
  t.integer :occurrence_count, default: 1
  t.datetime :first_seen_at
  t.datetime :last_seen_at
  t.timestamps

  t.index [:fingerprint, :status]
  t.index [:severity, :created_at]
  t.index [:status, :last_seen_at]
end
```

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

```ruby
# app/services/error_tracker.rb
def generate_fingerprint(exception, context = {})
  components = [
    exception.class.name,
    sanitize_message(exception.message),
    extract_top_frames(exception.backtrace, count: 3)
  ].join('|')

  Digest::SHA256.hexdigest(components)[0..15]  # 16-char hash
end

def sanitize_message(message)
  # Remove dynamic content (IDs, timestamps, etc.)
  message
    .gsub(/\d+/, 'N')                    # 123 → N
    .gsub(/0x[0-9a-f]+/, '0xHEX')       # 0x7f8b → 0xHEX
    .gsub(/\b\w{8}-\w{4}-\w{4}-\w{4}-\w{12}\b/, 'UUID')  # UUIDs
    .downcase
    .strip
end

def extract_top_frames(backtrace, count: 3)
  return [] unless backtrace

  backtrace
    .first(count)
    .map { |frame| frame.split(':in').first }  # Remove method names
    .join('|')
end
```

**Example**:
```ruby
# Error 1
StandardError: TodoList with ID 123 not found
  app/services/sync/pull_service.rb:45
  app/workers/pull_sync_worker.rb:12

# Error 2
StandardError: TodoList with ID 456 not found
  app/services/sync/pull_service.rb:45
  app/workers/pull_sync_worker.rb:12

# Both generate same fingerprint:
# SHA256(StandardError|todolist with id n not found|app/services/sync/pull_service.rb|app/workers/pull_sync_worker.rb)[0..15]
```

---

## Usage

### In Application Code

```ruby
# app/services/sync/pull_service.rb
def fetch_external_todolists
  external_api_client.get_todolists
rescue Faraday::TimeoutError => e
  ErrorTracker.track_error(e, context: {
    operation: 'pull',
    external_api_url: ENV['EXTERNAL_API_URL'],
    request_id: Current.request_id
  })
  raise
end
```

### In Workers

```ruby
# app/workers/pull_sync_worker.rb
class PullSyncWorker
  include Sidekiq::Worker
  sidekiq_options retry: 3

  def perform
    Sync::Orchestrator.new.perform
  rescue => e
    ErrorTracker.track_error(e, context: {
      worker: self.class.name,
      jid: jid,
      queue: queue
    })
    raise  # Let Sidekiq retry
  end
end
```

### In Controllers

```ruby
# app/controllers/application_controller.rb
class ApplicationController < ActionController::Base
  rescue_from StandardError do |exception|
    ErrorTracker.track_error(exception, context: {
      controller: controller_name,
      action: action_name,
      params: params.to_unsafe_h,
      request_id: request.uuid
    })

    render json: { error: 'Internal server error' }, status: 500
  end
end
```

---

## ErrorTracker Service

```ruby
# app/services/error_tracker.rb
class ErrorTracker
  SEVERITY_MAP = {
    'Faraday::TimeoutError' => 'low',           # Transient
    'Faraday::ConnectionFailed' => 'medium',    # Network issue
    'ActiveRecord::RecordNotFound' => 'high',   # Logic error
    'StandardError' => 'critical'                # Unknown
  }.freeze

  def self.track_error(exception, context: {})
    new(exception, context).track
  end

  def initialize(exception, context = {})
    @exception = exception
    @context = context
  end

  def track
    fingerprint = generate_fingerprint(@exception, @context)

    error_log = ErrorLog.find_or_initialize_by(fingerprint: fingerprint)

    if error_log.new_record?
      error_log.assign_attributes(
        error_class: @exception.class.name,
        error_message: @exception.message,
        backtrace: extract_backtrace(@exception),
        context: @context,
        severity: determine_severity(@exception),
        status: 'new',
        occurrence_count: 1,
        first_seen_at: Time.current,
        last_seen_at: Time.current
      )
    else
      error_log.increment!(:occurrence_count)
      error_log.update!(
        last_seen_at: Time.current,
        context: merge_context(error_log.context, @context)
      )
    end

    error_log.save!

    # Alert if critical
    notify_admins(error_log) if error_log.severity == 'critical'

    error_log
  end

  private

  def extract_backtrace(exception)
    return [] unless exception.backtrace

    exception.backtrace.first(20).map do |frame|
      {
        file: frame.split(':in').first,
        line: frame.match(/:(\d+)/)[1].to_i,
        method: frame.match(/:in `(.+)'$/)[1] rescue nil
      }
    end
  end

  def merge_context(old_context, new_context)
    # Keep old context, add new if keys don't exist
    old_context.merge(new_context) { |key, old_val, new_val| old_val }
  end

  def notify_admins(error_log)
    # TODO: Send email/Slack notification
    Rails.logger.error({
      event: 'critical_error',
      fingerprint: error_log.fingerprint,
      error_class: error_log.error_class,
      message: error_log.error_message,
      occurrences: error_log.occurrence_count
    }.to_json)
  end
end
```

---

## Admin Dashboard

### Browse Errors

```
GET /admin/sync/errors

Filters:
- Severity: critical, high, medium, low
- Status: new, investigating, resolved, ignored
- Date range: last 24h, 7d, 30d

Table columns:
- Fingerprint (short hash)
- Error class
- Message (truncated)
- Occurrences
- Severity badge
- First/Last seen
- Actions (View, Resolve, Ignore)
```

### Error Details

```
GET /admin/sync/errors/:fingerprint

Shows:
- Full error message
- Stack trace (syntax highlighted)
- Occurrence count graph (last 7 days)
- Context JSON (collapsible)
- Related sync_logs
- Resolution form
```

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

```ruby
# SLOW: Full table scan
ErrorLog.where(status: 'new').order(created_at: :desc)

# FAST: Use index
ErrorLog.where(status: 'new').order(last_seen_at: :desc)
# Uses index: [:status, :last_seen_at]
```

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

```ruby
# spec/services/error_tracker_spec.rb
RSpec.describe ErrorTracker do
  describe '.track_error' do
    it 'creates new error log with fingerprint' do
      exception = StandardError.new('Test error')

      expect {
        ErrorTracker.track_error(exception, context: { foo: 'bar' })
      }.to change(ErrorLog, :count).by(1)

      error_log = ErrorLog.last
      expect(error_log.fingerprint).to be_present
      expect(error_log.error_class).to eq('StandardError')
      expect(error_log.occurrence_count).to eq(1)
    end

    it 'increments occurrence for duplicate error' do
      exception = StandardError.new('Duplicate error')

      ErrorTracker.track_error(exception)

      expect {
        ErrorTracker.track_error(exception)
      }.to change { ErrorLog.last.occurrence_count }.from(1).to(2)
    end

    it 'generates same fingerprint for similar errors' do
      error1 = StandardError.new('TodoList 123 not found')
      error2 = StandardError.new('TodoList 456 not found')

      tracker1 = ErrorTracker.new(error1, {})
      tracker2 = ErrorTracker.new(error2, {})

      expect(tracker1.send(:generate_fingerprint, error1, {})).to eq(
        tracker2.send(:generate_fingerprint, error2, {})
      )
    end
  end
end
```

### Integration Tests

```ruby
# spec/integration/error_tracking_spec.rb
RSpec.describe 'Error Tracking Integration' do
  it 'tracks sync errors and groups them' do
    # Simulate sync failures
    5.times do
      begin
        raise StandardError, 'External API timeout'
      rescue => e
        ErrorTracker.track_error(e, context: { operation: 'sync' })
      end
    end

    error_log = ErrorLog.find_by(error_class: 'StandardError')
    expect(error_log.occurrence_count).to eq(5)
    expect(error_log.status).to eq('new')
  end
end
```

---

## Further Reading

- `docs/ARCHITECTURE.md` - System design
- `docs/PERFORMANCE.md` - Optimization strategies
- `docs/TESTING.md` - Test coverage
- `TIMESCALEDB_PROPOSAL.md` - Time-series optimization
