# Pre-Phase Checklist - Phase Readiness Gate

**Purpose**: Ensure all prerequisites, clarifications, and preparations are complete BEFORE beginning each phase.

This checklist prevents:
- ❌ Starting work with unclear requirements
- ❌ Missing dependencies from previous phases
- ❌ Ambiguous acceptance criteria
- ❌ Uncoordinated agent handoffs
- ❌ Scope creep or requirement drift

---

## How to Use This Checklist

**Responsible Agent**: 🎯 product-owner-process-steward

**Timing**: Complete this checklist BEFORE any agent begins work on a new phase

**Process**:
1. Copy the relevant phase section below
2. Complete ALL items in the checklist
3. Create a pre-phase report: `reports/PHASE_N_PRE_START.md`
4. Get sign-off from all agents
5. Only then: Begin phase work

---

## Universal Pre-Phase Requirements

**For ALL phases, verify:**

### 1. Previous Phase Complete
- [ ] Previous phase git tag exists and is signed
- [ ] All tasks in previous PHASE_N_TASKS.md marked ✅
- [ ] Phase completion report created and validated
- [ ] No outstanding rework items from previous phase
- [ ] PROJECT_PLAN.md updated with previous phase status

### 2. Documentation Alignment
- [ ] Read relevant sections of docs/ARCHITECTURE.md
- [ ] Review relevant sections of NOTES.txt
- [ ] Check README.md for any applicable specifications
- [ ] Review existing code (if past Phase 1) for patterns to follow
- [ ] Identify any conflicts between documentation sources

### 3. Agent Readiness
- [ ] All agents understand their responsibilities for this phase
- [ ] Agent coordination points identified
- [ ] Handoff sequence defined
- [ ] Blockers anticipated and mitigation plans ready
- [ ] Communication channels established

### 4. Technical Prerequisites
- [ ] Development environment working (from Phase 1)
- [ ] All dependencies from previous phases available
- [ ] Database migrations up to date (if applicable)
- [ ] Tests from previous phases still passing
- [ ] No failing tests or broken builds

### 5. Success Criteria Clarity
- [ ] Deliverables clearly defined
- [ ] Acceptance criteria measurable
- [ ] Quality gates established
- [ ] Coverage targets confirmed
- [ ] Performance targets (if applicable) documented

### 6. Scope Agreement
- [ ] No scope creep from previous phase
- [ ] Current phase scope clearly bounded
- [ ] "Out of scope" items documented
- [ ] Dependencies on future phases identified
- [ ] Technical debt decisions made

---

## Phase 1: Project Setup & Foundation

### Additional Requirements

#### Environment Clarity
- [ ] Ruby version confirmed: 3.2.2
- [ ] PostgreSQL version confirmed: 15
- [ ] Redis version confirmed: 7.2
- [ ] Node.js version confirmed: 18+
- [ ] Docker installation verified (if using Docker)

#### Tooling Decisions
- [ ] Docker vs local development decided
- [ ] Text editor / IDE chosen and configured
- [ ] Git workflow understood by all agents
- [ ] Conventional commit format agreed upon
- [ ] Branch naming convention established

#### Configuration Planning
- [ ] .env.example structure reviewed
- [ ] All required environment variables listed
- [ ] Sensitive values handling strategy defined
- [ ] Default values for development confirmed

#### Gem Selection
- [ ] All gems from README.md tech stack listed
- [ ] Gem versions pinned or flexible (decision made)
- [ ] No conflicting gem dependencies
- [ ] License compatibility checked

#### Testing Strategy
- [ ] 80% coverage target confirmed
- [ ] Pragmatic TDD approach understood
- [ ] SimpleCov configuration agreed upon
- [ ] Test file organization structure defined

#### UI Framework Setup
- [ ] Tailwind CSS configuration understood
- [ ] DaisyUI version and theme selected
- [ ] Mobile-first breakpoints defined
- [ ] Dark mode strategy decided

#### Ambiguity Resolution
- [ ] **Clarification 1**: Docker image base (ruby:3.2.2-alpine vs ruby:3.2.2)?
  - Decision: ________________
  - Reason: ________________

- [ ] **Clarification 2**: Sidekiq web UI authentication method?
  - Decision: ________________
  - Reason: ________________

- [ ] **Clarification 3**: Which DaisyUI theme (light/dark/custom)?
  - Decision: ________________
  - Reason: ________________

#### Sign-Off
- [ ] rails-expert: Ready to initialize Rails app
- [ ] tdd-orchestrator: Ready to configure test framework
- [ ] ui-designer: Ready to setup frontend tooling
- [ ] product-owner-process-steward: All prerequisites met

---

## Phase 2: Core Data Models & Repository Layer

### Additional Requirements

#### Model Design Clarity
- [ ] All model fields from docs/ARCHITECTURE.md listed
- [ ] Data types for each field confirmed
- [ ] Null constraints decided
- [ ] Default values identified
- [ ] Enum values defined

#### Association Strategy
- [ ] `has_many` relationships mapped
- [ ] `belongs_to` relationships mapped
- [ ] `dependent: :destroy` vs `dependent: :nullify` decided
- [ ] Inverse relationships defined

#### Index Planning
- [ ] All indexes from docs/ARCHITECTURE.md listed
- [ ] Composite indexes identified
- [ ] Unique constraints documented
- [ ] Partial indexes (with WHERE clause) defined

#### Migration Strategy
- [ ] Migration naming convention agreed
- [ ] Rollback procedures understood
- [ ] Data migration needs identified (if any)
- [ ] Migration testing approach defined

#### Soft Delete Implementation
- [ ] Soft delete column name: `deleted_at`
- [ ] Soft delete behavior for associations clear
- [ ] Default scope handling decided
- [ ] Hard delete cleanup strategy understood (90 days)

#### Factory Design
- [ ] FactoryBot naming convention agreed
- [ ] Trait strategy defined
- [ ] Association handling in factories clear
- [ ] Sequence usage for unique fields defined

#### Ambiguity Resolution
- [ ] **Clarification 1**: Should `source_id` be indexed as unique globally or scoped?
  - Decision: Scoped unique index (WHERE deleted_at IS NULL)
  - Reason: Per docs/ARCHITECTURE.md:134

- [ ] **Clarification 2**: Sync status enum values exact strings?
  - Decision: 'pending', 'synced', 'failed'
  - Reason: Per docs/ARCHITECTURE.md:137

- [ ] **Clarification 3**: JSONB metadata field structure standardized?
  - Decision: ________________
  - Reason: ________________

#### Sign-Off
- [ ] rails-expert: Ready to create models and migrations
- [ ] tdd-orchestrator: Ready to write model specs first
- [ ] product-owner-process-steward: All specs from docs validated

---

## Phase 3: External API Client & Resilience Patterns

### Additional Requirements

#### API Contract Understanding
- [ ] External API base URL format confirmed
- [ ] All endpoints documented (/todolists, /todoitems)
- [ ] Request/response formats validated
- [ ] Error response formats understood
- [ ] Rate limits identified (or confirmed none)

#### Retry Configuration
- [ ] Retry attempt count: 3 (per NOTES.txt:111)
- [ ] Retry delays: 1s, 5s, 25s (per NOTES.txt:112)
- [ ] Retry conditions: 5xx errors, timeouts
- [ ] Non-retryable errors: 4xx (except 429)

#### Circuit Breaker Configuration
- [ ] Failure threshold: 5 (per NOTES.txt:120)
- [ ] Timeout duration: 60 seconds (per NOTES.txt:121)
- [ ] Half-open test strategy defined
- [ ] State persistence in Redis confirmed

#### Caching Strategy
- [ ] Cache TTL: 2 minutes (per docs/PERFORMANCE.md:27)
- [ ] Cache key format decided
- [ ] Cache invalidation strategy clear
- [ ] Redis namespace for cache keys defined

#### Timeout Configuration
- [ ] Connect timeout: 5 seconds (per docs/SYNC_WORKFLOW.md:30)
- [ ] Read timeout: 30 seconds (per docs/SYNC_WORKFLOW.md:30)
- [ ] Overall request timeout handling

#### WebMock Stub Design
- [ ] All HTTP scenarios identified
- [ ] Success response stubs defined
- [ ] Error response stubs defined
- [ ] Timeout simulation strategy clear

#### Ambiguity Resolution
- [ ] **Clarification 1**: URL mapping - local uses `/todos`, external uses `/todoitems`?
  - Decision: Confirmed - implement mapping in client
  - Reason: Per docs/ARCHITECTURE.md:93-96

- [ ] **Clarification 2**: Should cache be per-list or global?
  - Decision: ________________
  - Reason: ________________

- [ ] **Clarification 3**: Circuit breaker scope - per API or per endpoint?
  - Decision: Per API (shared state)
  - Reason: Simpler, prevents cascade failures

#### Sign-Off
- [ ] rails-expert: Ready to implement client and circuit breaker
- [ ] tdd-orchestrator: Ready to write comprehensive client tests
- [ ] product-owner-process-steward: All resilience patterns validated

---

## Phase 4: Sync Engine Implementation (TDD Core)

⚠️ **CRITICAL PHASE** - Most complex, requires strict TDD

### Additional Requirements

#### Sync Workflow Clarity
- [ ] Pull sync steps documented (docs/SYNC_WORKFLOW.md:24-44)
- [ ] Push sync steps documented (docs/SYNC_WORKFLOW.md:47-77)
- [ ] Conflict resolution strategy clear (last-write-wins)
- [ ] Idempotency strategy confirmed (source_id check)

#### Conflict Resolution Logic
- [ ] Timestamp comparison logic defined
- [ ] 1-second conflict window confirmed (NOTES.txt:161)
- [ ] Conflict logging requirements clear
- [ ] Manual resolution interface plan (Phase 7)

#### Batch Processing
- [ ] Batch size: 50 records (per NOTES.txt:41)
- [ ] Batch transaction strategy defined
- [ ] Partial failure handling clear
- [ ] Batch progress tracking approach

#### Idempotency Guarantees
- [ ] `find_or_initialize_by(source_id:)` pattern confirmed
- [ ] Duplicate prevention strategy for retries clear
- [ ] Safe retry scenarios documented
- [ ] Network failure mid-operation handling

#### Service Object Design
- [ ] PullService responsibilities clear
- [ ] PushService responsibilities clear
- [ ] ConflictResolver extraction timing decided
- [ ] SyncOrchestrator coordination logic defined

#### TDD Workflow Agreement
- [ ] tdd-orchestrator writes ALL tests first (confirmed)
- [ ] rails-expert waits for tests (confirmed)
- [ ] Red-Green-Refactor cycle strict (confirmed)
- [ ] Test isolation strategy agreed

#### Integration Test Scope
- [ ] Full bidirectional sync scenario defined
- [ ] Conflict scenarios documented
- [ ] Network failure scenarios listed
- [ ] Edge cases from NOTES.txt:152-223 prioritized

#### Ambiguity Resolution
- [ ] **Clarification 1**: If timestamps equal, which wins?
  - Decision: External wins (tie-breaker)
  - Reason: Match behavior when both modified

- [ ] **Clarification 2**: Soft delete propagation - immediate or batch?
  - Decision: Batch with next push sync
  - Reason: Consistency with other push operations

- [ ] **Clarification 3**: Should sync be atomic (all-or-nothing) or incremental?
  - Decision: Incremental with partial failure handling
  - Reason: Per NOTES.txt:164-170, maximize progress

- [ ] **Clarification 4**: Circuit breaker checked before each service or once?
  - Decision: Once at orchestrator level
  - Reason: Prevent redundant checks

#### Sign-Off
- [ ] tdd-orchestrator: Ready to drive TDD process
- [ ] rails-expert: Ready to implement under TDD
- [ ] product-owner-process-steward: All sync workflows validated
- [ ] senior-code-reviewer: Ready to review service architecture

---

## Phase 5: Background Jobs & Scheduling

### Additional Requirements

#### Worker Responsibilities
- [ ] PullSyncWorker: Async pull sync
- [ ] PushSyncWorker: Async push sync
- [ ] SyncSchedulerWorker: Cron orchestrator
- [ ] CleanupWorker: Soft delete cleanup

#### Cron Schedule
- [ ] SyncScheduler: Every 5 minutes (*/5 * * * *)
- [ ] CleanupWorker: Daily 2 AM (0 2 * * *)
- [ ] Cron syntax validated
- [ ] Timezone handling decided

#### Retry Configuration
- [ ] Sidekiq retry: 3 attempts
- [ ] Backoff: exponential (Sidekiq default)
- [ ] Dead job queue handling
- [ ] Error notification strategy

#### Queue Priorities
- [ ] Critical queue: 5
- [ ] Default queue: 3
- [ ] Low priority queue: 1
- [ ] Queue assignment logic

#### Error Tracking Implementation
- [ ] Fingerprint generation algorithm clear
- [ ] Error grouping logic defined
- [ ] Occurrence count increment strategy
- [ ] Error status workflow (new → resolved)

#### Cleanup Strategy
- [ ] Soft delete retention: 90 days (NOTES.txt:66)
- [ ] Sync log retention: 30 days
- [ ] Cleanup batch size decided
- [ ] Cleanup transaction strategy

#### Ambiguity Resolution
- [ ] **Clarification 1**: Should workers be idempotent?
  - Decision: Yes, safe to retry
  - Reason: Network failures possible

- [ ] **Clarification 2**: Error tracker - separate table or append-only?
  - Decision: Separate ErrorLog table with updates
  - Reason: Per docs/ERROR_TRACKING.md:11-28

- [ ] **Clarification 3**: Sidekiq UI authentication method?
  - Decision: ________________
  - Reason: ________________

#### Sign-Off
- [ ] rails-expert: Ready to implement workers
- [ ] tdd-orchestrator: Ready to test async behavior
- [ ] product-owner-process-steward: Scheduling validated
- [ ] senior-code-reviewer: Ready to review worker patterns

---

## Phase 6: Admin Dashboard Foundation

### Additional Requirements

#### Mobile-First Design
- [ ] Minimum width: 320px (NOTES.txt:87)
- [ ] Breakpoints: 320, 640, 768, 1024, 1280px
- [ ] Touch target minimum: 44px (WCAG 2.1 AA)
- [ ] Bottom navigation for mobile confirmed

#### Layout Structure
- [ ] Mobile: Bottom navigation
- [ ] Tablet/Desktop: Sidebar navigation
- [ ] Responsive transition breakpoint: 768px
- [ ] Header/footer design decided

#### DaisyUI Theme
- [ ] Theme selection: light/dark/custom
- [ ] Dark mode toggle implementation
- [ ] Color palette defined
- [ ] Component style customization scope

#### Hotwire/Turbo Setup
- [ ] Turbo Frames for partial updates
- [ ] Turbo Streams for real-time updates
- [ ] Stimulus controllers organization
- [ ] Progressive enhancement strategy

#### PWA Manifest
- [ ] App name and description
- [ ] Icon sizes (192x192, 512x512)
- [ ] Theme color
- [ ] Start URL and display mode

#### Route Structure
- [ ] Admin namespace: `/admin/sync/`
- [ ] All routes RESTful
- [ ] Authentication strategy (Phase 7?)
- [ ] Authorization approach decided

#### Ambiguity Resolution
- [ ] **Clarification 1**: Authentication in Phase 6 or Phase 7?
  - Decision: Phase 7 (basic auth for now)
  - Reason: Foundation first, features after

- [ ] **Clarification 2**: Which DaisyUI components to use?
  - Decision: Cards, buttons, forms, stats, badges
  - Reason: Match dashboard mockup needs

- [ ] **Clarification 3**: Real-time updates frequency?
  - Decision: On-demand Turbo Stream updates
  - Reason: Efficient, no polling

#### Sign-Off
- [ ] ui-designer: Ready to design mobile-first layout
- [ ] rails-expert: Ready to create admin controllers
- [ ] tdd-orchestrator: Ready to test responsive behavior
- [ ] product-owner-process-steward: Mobile-first requirements validated

---

## Phase 7: Admin Dashboard Features

### Additional Requirements

#### Dashboard Metrics
- [ ] Sync success rate calculation clear
- [ ] Sync duration aggregation defined
- [ ] Conflict rate formula confirmed
- [ ] Chart types selected (Chart.js)

#### Sync Logs View
- [ ] Pagination: Kaminari, 25 per page
- [ ] Search fields: operation, status, date range
- [ ] Filter options defined
- [ ] Export format: CSV

#### Error Logs View
- [ ] Grouping by fingerprint clear
- [ ] Sorting: by occurrence count, recent
- [ ] Resolution workflow defined
- [ ] Detail view content decided

#### Conflicts View
- [ ] Side-by-side diff format
- [ ] Manual resolution actions defined
- [ ] Swipe gesture implementation
- [ ] Resolution history tracking

#### Settings View
- [ ] Editable settings list confirmed
- [ ] Validation rules per setting
- [ ] Persistence strategy clear
- [ ] Settings reset capability

#### Real-Time Updates
- [ ] Turbo Stream broadcast events defined
- [ ] Update frequency/triggers clear
- [ ] Connection handling strategy
- [ ] Fallback for no WebSocket

#### Ambiguity Resolution
- [ ] **Clarification 1**: Should settings persist in DB or ENV?
  - Decision: DB (via SyncMetadata model)
  - Reason: Runtime changes without restart

- [ ] **Clarification 2**: Conflict resolution - save both versions or choose one?
  - Decision: Choose one, log other
  - Reason: Simpler UX, matches last-write-wins

- [ ] **Clarification 3**: Chart.js - which chart types?
  - Decision: Line (trends), Doughnut (distribution)
  - Reason: Best for time-series and categorical data

#### Sign-Off
- [ ] ui-designer: Ready to implement all views
- [ ] rails-expert: Ready to optimize queries
- [ ] tdd-orchestrator: Ready to test interactions
- [ ] product-owner-process-steward: Features match README.md:186-206
- [ ] senior-code-reviewer: Ready to review controller/view patterns

---

## Phase 8: Performance Optimization & Metrics

⚠️ **CRITICAL PHASE** - Replaces ALL placeholders

### Additional Requirements

#### Benchmark Environment
- [ ] Test dataset size: 500 lists, 5000 items
- [ ] Benchmark run count: 10 iterations
- [ ] Warmup runs: 2
- [ ] Measurement duration: 10 seconds each

#### Metrics to Capture
- [ ] All {{PLACEHOLDER}} variables from MOCKED_NUMBERS.md
- [ ] Test coverage percentage (SimpleCov)
- [ ] Sync duration (benchmark suite)
- [ ] Memory usage (memory_profiler)
- [ ] Database query times (EXPLAIN ANALYZE)

#### Optimization Targets
- [ ] N+1 queries: Zero
- [ ] Cache hit rate: >70%
- [ ] Database queries: <50ms average
- [ ] Full sync: <15s (500 lists)

#### Placeholder Replacement Process
- [ ] List all files containing placeholders
- [ ] Create replacement script (scripts/replace_placeholders.rb)
- [ ] Run benchmarks and capture values
- [ ] Execute replacement script
- [ ] Verify zero placeholders remain (grep)

#### Documentation Updates
- [ ] NOTES.txt updated
- [ ] README.md updated
- [ ] All docs/*.md updated
- [ ] TIMESCALEDB_PROPOSAL.md updated

#### Ambiguity Resolution
- [ ] **Clarification 1**: If benchmark fails to meet target, adjust target or code?
  - Decision: Fix code first, document if target unrealistic
  - Reason: Targets based on reasonable expectations

- [ ] **Clarification 2**: Metrics format - integers or floats?
  - Decision: Match format in MOCKED_NUMBERS.md
  - Reason: Consistency

- [ ] **Clarification 3**: Should materialized views be created in this phase?
  - Decision: Yes, for dashboard metrics
  - Reason: Performance optimization scope

#### Sign-Off
- [ ] rails-expert: Ready to optimize and run benchmarks
- [ ] product-owner-process-steward: Ready to capture and replace metrics
- [ ] tdd-orchestrator: Performance regression tests ready
- [ ] senior-code-reviewer: Ready to review optimizations

---

## Phase 9: Final Testing & Documentation

### Additional Requirements

#### Test Coverage Validation
- [ ] Target: 80%+ overall
- [ ] Services/Models: 90%+
- [ ] All critical paths covered
- [ ] Edge cases from NOTES.txt tested

#### Security Scan Preparation
- [ ] Brakeman configuration reviewed
- [ ] Known false positives documented
- [ ] Security best practices checklist ready

#### Accessibility Testing
- [ ] WCAG 2.1 AA requirements documented
- [ ] axe-core CLI installed
- [ ] Test viewports defined
- [ ] Screen reader testing plan

#### Mobile Testing Plan
- [ ] iOS Safari (iPhone SE, 12 Pro)
- [ ] Android Chrome (Pixel, Samsung)
- [ ] iPad (768px, 1024px)
- [ ] Touch interaction testing

#### Deployment Guide Scope
- [ ] Server requirements listed
- [ ] Installation steps documented
- [ ] Environment variables explained
- [ ] Systemd service files provided
- [ ] Nginx configuration included

#### Final Documentation Review
- [ ] All placeholders verified replaced
- [ ] Links tested and working
- [ ] Code examples accurate
- [ ] Setup instructions validated

#### Ambiguity Resolution
- [ ] **Clarification 1**: Lighthouse audit - which pages to test?
  - Decision: Admin dashboard main pages
  - Reason: Representative of app performance

- [ ] **Clarification 2**: Production deployment - which platform?
  - Decision: Ubuntu 20.04+ (generic Linux)
  - Reason: Most common, cloud-agnostic

- [ ] **Clarification 3**: Should we include Docker deployment guide?
  - Decision: Yes, separate section
  - Reason: Popular deployment option

#### Sign-Off
- [ ] tdd-orchestrator: All tests validated
- [ ] rails-expert: Production config reviewed
- [ ] ui-designer: Accessibility audit complete
- [ ] product-owner-process-steward: Documentation accurate
- [ ] senior-code-reviewer: Final code review complete

---

## Template: Pre-Phase Report

**File**: `reports/PHASE_N_PRE_START.md`

```markdown
# Phase N Pre-Start Report

**Phase**: N - Phase Name
**Prepared By**: product-owner-process-steward
**Date**: YYYY-MM-DD

---

## Checklist Completion

- [x] Universal requirements (6 categories)
- [x] Phase-specific requirements
- [x] All ambiguities resolved
- [x] All sign-offs obtained

---

## Resolved Ambiguities

### Ambiguity 1: [Question]
- **Decision**: [What was decided]
- **Reason**: [Why this decision]
- **Impact**: [How this affects implementation]

### Ambiguity 2: [Question]
- **Decision**: [What was decided]
- **Reason**: [Why this decision]
- **Impact**: [How this affects implementation]

---

## Agent Sign-Offs

- [x] rails-expert - Ready to proceed
- [x] tdd-orchestrator - Ready to proceed
- [x] ui-designer - Ready to proceed (if applicable)
- [x] product-owner-process-steward - All prerequisites met
- [x] senior-code-reviewer - Review strategy confirmed

---

## Identified Risks

| Risk | Mitigation | Owner |
|------|-----------|-------|
| Example risk | How to mitigate | Agent name |

---

## Dependencies

### From Previous Phases
- Item 1
- Item 2

### For Future Phases
- Item 1
- Item 2

---

## Approval

✅ Phase N is ready to begin.

**Next Action**: Open PHASE_N_TASKS.md and start first task.

**Signed**: product-owner-process-steward | YYYY-MM-DD
```

---

## Summary

**Before starting ANY phase:**

1. ✅ Complete universal checklist (6 categories)
2. ✅ Complete phase-specific checklist
3. ✅ Resolve ALL ambiguities
4. ✅ Get ALL agent sign-offs
5. ✅ Create pre-start report
6. ✅ Then and ONLY then: Begin phase work

This prevents costly rework and ensures smooth execution.

---

**Next**: After completing checklist, proceed to PHASE_N_TASKS.md
