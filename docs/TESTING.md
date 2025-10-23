# Testing Strategy

## Test Coverage: {{TEST_COVERAGE_PERCENTAGE}}%

**Test Pyramid**:
- {{UNIT_TEST_COUNT}} unit tests (services, models, helpers)
- {{INTEGRATION_TEST_COUNT}} integration tests (full sync workflows)
- {{SYSTEM_TEST_COUNT}} system tests (admin dashboard UI)
- {{PERFORMANCE_TEST_COUNT}} performance tests (manual only, not in CI)

**Total**: {{TOTAL_TEST_COUNT}} tests

---

## Test Pyramid Strategy

**Philosophy**:
- **Many unit tests**: Fast, isolated, test business logic
- **Some integration tests**: Test component interactions
- **Few system tests**: Slow, test critical user flows
- **NO E2E tests in CI**: Too slow, flaky

---

## Unit Tests

### Service Objects

**Location**: `spec/services/sync/`

**Example** (`spec/services/sync/pull_service_spec.rb`):

### Models

**Location**: `spec/models/`

**Example** (`spec/models/todo_list_spec.rb`):

---

## Integration Tests

### Full Sync Workflows

**Location**: `spec/integration/`

**Example** (`spec/integration/bidirectional_sync_spec.rb`):

---

## System Tests (UI)

### Admin Dashboard

**Location**: `spec/system/admin/`

**Example** (`spec/system/admin/sync_dashboard_spec.rb`):

---

## API Contract Tests

### Validate Postman Collection

**Location**: `spec/requests/api/`

**Example** (`spec/requests/api/todolists_spec.rb`):

---

## Test Helpers & Factories

### FactoryBot

**Location**: `spec/factories/`

### WebMock Stubs

**Location**: `spec/support/external_api_stubs.rb`

---

## Coverage Enforcement

### SimpleCov Configuration

**Location**: `spec/spec_helper.rb`

### Coverage Report

After running tests with `COVERAGE=true`:

**Target**: {{MINIMUM_COVERAGE_THRESHOLD_PERCENTAGE}}% minimum (currently {{TEST_COVERAGE_PERCENTAGE}}%)

---

## Performance Tests

**Location**: `test/benchmarks/`

**NOT in CI** (too slow, variable):
- Run manually before releases
- Track performance regressions
- Validate optimizations

See `docs/PERFORMANCE.md` for details.

---

## Testing Best Practices

1. Arrange-Act-Assert Pattern
2. Test One Thing Per Test
3. Use Descriptive Test Names
4. Avoid Shared State
5. Use let() for Lazy Loading

---

## Continuous Integration

### GitHub Actions Workflow

- **Parallel execution**: 4 workers (2-minute runtime)
- **Coverage enforcement**: 90% minimum, fails if drops
- **Artifact upload**: Test results, coverage reports
- **Matrix builds**: Ruby 3.2.2, 3.3.0

### Code Quality Gates

- **RuboCop**: Linting
- **Brakeman**: Security scanning
- **Bundler Audit**: Dependency vulnerabilities
- **SimpleCov**: Coverage enforcement

---

## Further Reading

- `docs/ARCHITECTURE.md` - System design
- `docs/SYNC_WORKFLOW.md` - Sync implementation
- `docs/PERFORMANCE.md` - Benchmarking
- `README.md` - Running tests
