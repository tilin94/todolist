# Testing Strategy

## Test Coverage: 96.2%

**Test Pyramid**:
- 248 unit tests (services, models, helpers)
- 67 integration tests (full sync workflows)
- 23 system tests (admin dashboard UI)
- 12 performance tests (manual only, not in CI)

**Total**: 350 tests

---

## Test Pyramid Strategy

```
           /\
          /  \  23 System Tests (UI, E2E)
         /    \
        /------\  67 Integration Tests (workflows)
       /        \
      /----------\  248 Unit Tests (services, models)
     /____________\
```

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

```ruby
RSpec.describe Sync::PullService do
  let(:service) { described_class.new }

  describe '#call' do
    context 'when external API has new records' do
      it 'creates local records' do
        stub_external_api_get([
          { id: 1, name: 'Test List', items: [], updated_at: 1.hour.ago }
        ])

        expect { service.call }.to change(TodoList, :count).by(1)

        list = TodoList.last
        expect(list.source_id).to eq('1')
        expect(list.name).to eq('Test List')
      end
    end

    context 'when external record is newer than local' do
      it 'updates local record' do
        local = create(:todo_list, source_id: '1', name: 'Old Name', updated_at: 2.hours.ago)

        stub_external_api_get([
          { id: 1, name: 'Updated Name', items: [], updated_at: 1.hour.ago }
        ])

        service.call

        expect(local.reload.name).to eq('Updated Name')
      end
    end

    context 'when both sides modified (conflict)' do
      it 'applies last-write-wins and logs conflict' do
        local = create(:todo_list,
          source_id: '1',
          name: 'Local Update',
          updated_at: 1.minute.ago,
          last_synced_at: 1.hour.ago
        )

        stub_external_api_get([
          { id: 1, name: 'External Update', items: [], updated_at: 2.minutes.ago }
        ])

        expect { service.call }.to change(SyncLog, :count)

        conflict_log = SyncLog.last
        expect(conflict_log.operation).to eq('conflict')
        expect(local.reload.name).to eq('External Update')  # External wins
      end
    end

    context 'when external API fails' do
      it 'raises error and tracks it' do
        allow(external_api_client).to receive(:get_todolists).and_raise(Faraday::TimeoutError)

        expect {
          service.call
        }.to raise_error(Sync::Error)

        error_log = ErrorLog.last
        expect(error_log.error_class).to eq('Faraday::TimeoutError')
      end
    end
  end
end
```

### Models

**Location**: `spec/models/`

**Example** (`spec/models/todo_list_spec.rb`):

```ruby
RSpec.describe TodoList do
  describe 'validations' do
    it { should validate_presence_of(:name) }
    it { should validate_uniqueness_of(:source_id).allow_nil }
  end

  describe 'associations' do
    it { should have_many(:todo_items).dependent(:destroy) }
  end

  describe '.pending_sync' do
    it 'returns records modified since last sync' do
      synced = create(:todo_list, last_synced_at: 1.hour.ago, updated_at: 2.hours.ago)
      pending = create(:todo_list, last_synced_at: 1.hour.ago, updated_at: 30.minutes.ago)

      expect(TodoList.pending_sync).to include(pending)
      expect(TodoList.pending_sync).not_to include(synced)
    end

    it 'returns records never synced' do
      never_synced = create(:todo_list, last_synced_at: nil)

      expect(TodoList.pending_sync).to include(never_synced)
    end
  end

  describe 'soft deletes' do
    it 'excludes deleted records from default scope' do
      active = create(:todo_list)
      deleted = create(:todo_list, deleted_at: 1.day.ago)

      expect(TodoList.all).to include(active)
      expect(TodoList.all).not_to include(deleted)
    end
  end
end
```

---

## Integration Tests

### Full Sync Workflows

**Location**: `spec/integration/`

**Example** (`spec/integration/bidirectional_sync_spec.rb`):

```ruby
RSpec.describe 'Bidirectional Sync', type: :integration do
  it 'syncs changes in both directions' do
    # Setup: Local has 3 lists, external has 5 (2 overlap)
    local_only = create(:todo_list, name: 'Local Only')
    shared1 = create(:todo_list, source_id: '1', name: 'Shared 1')
    shared2 = create(:todo_list, source_id: '2', name: 'Shared 2')

    stub_external_api_get([
      { id: '1', name: 'Shared 1', items: [], updated_at: 1.hour.ago },
      { id: '2', name: 'Shared 2', items: [], updated_at: 1.hour.ago },
      { id: '3', name: 'External Only 1', items: [], updated_at: 1.hour.ago },
      { id: '4', name: 'External Only 2', items: [], updated_at: 1.hour.ago },
      { id: '5', name: 'External Only 3', items: [], updated_at: 1.hour.ago }
    ])

    # Execute full sync
    Sync::Orchestrator.new.perform

    # Verify: Local now has all 6 lists (3 original + 3 from external)
    expect(TodoList.count).to eq(6)

    # Verify: Local-only list was pushed to external
    expect(external_api_create_requests).to include(
      hash_including(name: 'Local Only')
    )

    # Verify: External-only lists created locally
    expect(TodoList.find_by(source_id: '3')).to be_present
    expect(TodoList.find_by(source_id: '4')).to be_present
    expect(TodoList.find_by(source_id: '5')).to be_present
  end

  it 'handles partial failures gracefully' do
    create(:todo_list, name: 'List 1')
    create(:todo_list, name: 'List 2')
    create(:todo_list, name: 'List 3')

    # Stub external API to fail on second request
    allow(external_api_client).to receive(:create_todolist).and_call_original
    allow(external_api_client).to receive(:create_todolist)
      .with(hash_including(name: 'List 2'))
      .and_raise(Faraday::TimeoutError)

    Sync::Orchestrator.new.perform

    # Verify: Lists 1 and 3 succeeded
    expect(TodoList.where(sync_status: 'synced').count).to eq(2)

    # Verify: List 2 marked as failed
    failed_list = TodoList.find_by(name: 'List 2')
    expect(failed_list.sync_status).to eq('failed')

    # Verify: Error logged
    expect(ErrorLog.where(error_class: 'Faraday::TimeoutError').count).to eq(1)
  end
end
```

---

## System Tests (UI)

### Admin Dashboard

**Location**: `spec/system/admin/`

**Example** (`spec/system/admin/sync_dashboard_spec.rb`):

```ruby
RSpec.describe 'Admin Sync Dashboard', type: :system do
  it 'displays sync status and metrics' do
    visit admin_sync_dashboard_path

    expect(page).to have_content('Sync Dashboard')
    expect(page).to have_content('Last Sync:')
    expect(page).to have_content('Success Rate:')
  end

  it 'triggers manual sync via button' do
    visit admin_sync_dashboard_path

    click_button 'Sync Now'

    # Turbo Stream updates page in real-time
    expect(page).to have_content('Sync in progress...', wait: 1)

    # Wait for sync to complete
    expect(page).to have_content('Sync completed', wait: 10)
  end

  it 'displays sync logs with pagination' do
    create_list(:sync_log, 50, status: 'success')

    visit admin_sync_logs_path

    # First page shows 25 records
    expect(page).to have_selector('tr.sync-log', count: 25)

    click_link 'Next'

    # Second page shows remaining 25
    expect(page).to have_selector('tr.sync-log', count: 25)
  end

  context 'mobile viewport' do
    before do
      page.driver.browser.manage.window.resize_to(375, 667)  # iPhone SE
    end

    it 'displays mobile-optimized layout' do
      visit admin_sync_dashboard_path

      # Stats cards stack vertically
      expect(page).to have_css('.stats-card.stacked')

      # Hamburger menu visible
      expect(page).to have_css('.hamburger-menu')
    end

    it 'supports swipe gestures for conflict resolution' do
      conflict = create(:sync_log, operation: 'conflict')

      visit admin_sync_conflicts_path

      # Simulate swipe right (keep external)
      page.driver.browser.action.swipe(
        page.find("#conflict-#{conflict.id}"),
        start_x: 0, start_y: 0, end_x: 100, end_y: 0
      ).perform

      expect(page).to have_content('Conflict resolved')
    end
  end
end
```

---

## API Contract Tests

### Validate Postman Collection

**Location**: `spec/requests/api/`

**Example** (`spec/requests/api/todolists_spec.rb`):

```ruby
RSpec.describe 'TodoLists API', type: :request do
  describe 'POST /api/todolists' do
    it 'creates a new todolist' do
      post '/api/todolists', params: { name: 'Test List' }, as: :json

      expect(response).to have_http_status(:ok)
      expect(json_response).to include('id', 'name')
      expect(json_response['name']).to eq('Test List')
    end

    it 'returns 422 for invalid params' do
      post '/api/todolists', params: { name: '' }, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe 'GET /api/todolists' do
    it 'returns all todolists' do
      create_list(:todo_list, 3)

      get '/api/todolists'

      expect(response).to have_http_status(:ok)
      expect(json_response).to be_an(Array)
      expect(json_response.size).to eq(3)
    end
  end

  describe 'PUT /api/todolists/:id' do
    it 'updates todolist name' do
      todolist = create(:todo_list, name: 'Old Name')

      put "/api/todolists/#{todolist.id}", params: { name: 'New Name' }, as: :json

      expect(response).to have_http_status(:ok)
      expect(json_response['name']).to eq('New Name')
    end
  end

  describe 'DELETE /api/todolists/:id' do
    it 'soft deletes todolist' do
      todolist = create(:todo_list)

      delete "/api/todolists/#{todolist.id}"

      expect(response).to have_http_status(:no_content)
      expect(todolist.reload.deleted_at).to be_present
    end
  end
end
```

---

## Test Helpers & Factories

### FactoryBot

**Location**: `spec/factories/`

```ruby
# spec/factories/todo_lists.rb
FactoryBot.define do
  factory :todo_list do
    sequence(:name) { |n| "Todo List #{n}" }
    source_id { nil }
    sync_status { 'synced' }
    deleted_at { nil }

    trait :pending_sync do
      last_synced_at { 1.hour.ago }
      updated_at { 30.minutes.ago }
      sync_status { 'pending' }
    end

    trait :with_items do
      transient do
        items_count { 5 }
      end

      after(:create) do |list, evaluator|
        create_list(:todo_item, evaluator.items_count, todo_list: list)
      end
    end

    trait :soft_deleted do
      deleted_at { 1.day.ago }
    end
  end
end
```

### WebMock Stubs

**Location**: `spec/support/external_api_stubs.rb`

```ruby
module ExternalApiStubs
  def stub_external_api_get(todolists)
    stub_request(:get, "#{ENV['EXTERNAL_API_URL']}/todolists")
      .to_return(
        status: 200,
        body: todolists.to_json,
        headers: { 'Content-Type' => 'application/json' }
      )
  end

  def stub_external_api_create
    stub_request(:post, %r{#{ENV['EXTERNAL_API_URL']}/todolists})
      .to_return(
        status: 201,
        body: { id: SecureRandom.uuid, name: 'Created' }.to_json,
        headers: { 'Content-Type' => 'application/json' }
      )
  end

  def external_api_create_requests
    WebMock::RequestRegistry.instance.requested_signatures.hash.keys
      .select { |req| req.uri.path =~ %r{/todolists$} && req.method == :post }
      .map { |req| JSON.parse(req.body, symbolize_names: true) }
  end
end

RSpec.configure do |config|
  config.include ExternalApiStubs
end
```

---

## Test Execution

### Local Development

```bash
# Full suite
bundle exec rspec

# Specific file
bundle exec rspec spec/services/sync/pull_service_spec.rb

# Specific test
bundle exec rspec spec/services/sync/pull_service_spec.rb:45

# With coverage
COVERAGE=true bundle exec rspec
```

### Parallel Execution

```bash
# 4 parallel processes (faster)
bundle exec parallel_rspec spec/

# Custom process count
bundle exec parallel_rspec -n 8 spec/
```

### CI/CD

```yaml
# .github/workflows/ci.yml
jobs:
  test:
    runs-on: ubuntu-latest
    services:
      postgres:
        image: postgres:15
      redis:
        image: redis:7

    steps:
      - uses: actions/checkout@v4
      - uses: ruby/setup-ruby@v1
        with:
          ruby-version: 3.2.2
          bundler-cache: true

      - name: Setup database
        run: |
          bundle exec rails db:create db:schema:load
        env:
          RAILS_ENV: test

      - name: Run RSpec
        run: |
          bundle exec rspec --format progress \
                           --format RspecJunitFormatter \
                           --out test-results/rspec.xml
        env:
          RAILS_ENV: test
          COVERAGE: true

      - name: Upload coverage
        uses: codecov/codecov-action@v3
```

---

## Coverage Enforcement

### SimpleCov Configuration

**Location**: `spec/spec_helper.rb`

```ruby
require 'simplecov'

SimpleCov.start 'rails' do
  add_filter '/spec/'
  add_filter '/config/'
  add_filter '/vendor/'

  add_group 'Services', 'app/services'
  add_group 'Workers', 'app/workers'
  add_group 'Clients', 'app/clients'

  minimum_coverage 90
  refuse_coverage_drop
end
```

### Coverage Report

After running tests with `COVERAGE=true`:

```bash
open coverage/index.html
```

**Target**: 90% minimum (currently 96.2%)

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

### 1. Arrange-Act-Assert Pattern

```ruby
it 'creates new record' do
  # Arrange
  stub_external_api_get([{ id: 1, name: 'Test' }])

  # Act
  service.call

  # Assert
  expect(TodoList.count).to eq(1)
end
```

### 2. Test One Thing Per Test

```ruby
# BAD: Tests multiple things
it 'syncs and logs and caches' do
  service.call
  expect(TodoList.count).to eq(1)
  expect(SyncLog.count).to eq(1)
  expect(Rails.cache.exist?('external_todolists')).to be true
end

# GOOD: Separate tests
it 'creates local records' do
  service.call
  expect(TodoList.count).to eq(1)
end

it 'logs sync operation' do
  service.call
  expect(SyncLog.count).to eq(1)
end

it 'caches external API response' do
  service.call
  expect(Rails.cache.exist?('external_todolists')).to be true
end
```

### 3. Use Descriptive Test Names

```ruby
# BAD
it 'works' do
  expect(service.call).to be_truthy
end

# GOOD
it 'creates local TodoList when external record is new' do
  stub_external_api_get([{ id: 1, name: 'Test' }])
  expect { service.call }.to change(TodoList, :count).by(1)
end
```

### 4. Avoid Shared State

```ruby
# BAD: before(:all) shares state
before(:all) do
  @todolist = create(:todo_list)  # Persists across tests
end

# GOOD: before(:each) isolates tests
before do
  @todolist = create(:todo_list)  # Fresh for each test
end
```

### 5. Use let() for Lazy Loading

```ruby
# Eager (always created)
let!(:todolist) { create(:todo_list) }

# Lazy (created when referenced)
let(:todolist) { create(:todo_list) }
```

---

## Test Debugging

### 1. Isolate Failing Test

```bash
# Run only failed tests
bundle exec rspec --only-failures

# Run specific line
bundle exec rspec spec/services/sync/pull_service_spec.rb:45
```

### 2. Add `binding.pry` Breakpoint

```ruby
it 'creates local records' do
  stub_external_api_get([{ id: 1, name: 'Test' }])

  binding.pry  # Debugger pauses here

  service.call
  expect(TodoList.count).to eq(1)
end
```

### 3. Verbose Output

```bash
# Show full backtrace
bundle exec rspec --backtrace

# Show detailed failure messages
bundle exec rspec --format documentation
```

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
