# Phase 4: Sync Engine Implementation (TDD Core)

**Status**: 🔴 Not Started
**Duration**: 6-7 days
**Git Milestone**: `v0.4-sync-engine`
**Depends On**: Phase 3 Complete

⚠️ **CRITICAL PHASE**: This is the heart of the application. Strict TDD required for all service objects.

---

## Overview

Build the bidirectional sync engine using RED-GREEN-REFACTOR discipline. The tdd-orchestrator agent drives ALL development - rails-expert implements only after tests are written.

---

## Deliverables Checklist

- [ ] PullService (fetch external → update local)
- [ ] PushService (send local → update external)
- [ ] ConflictResolver (last-write-wins strategy)
- [ ] SyncOrchestrator (coordinates bidirectional sync)
- [ ] Service unit tests (90%+ coverage)
- [ ] Integration tests (full sync workflow)
- [ ] Idempotency guaranteed (source_id checks)
- [ ] Partial failure handling
- [ ] Batch operations (50 records/batch)

---

## TDD Workflow (STRICT)

### 🧪 tdd-orchestrator DRIVES, 🛤️ rails-expert IMPLEMENTS

**For EVERY feature**:
1. **RED**: tdd-orchestrator writes failing test
2. **GREEN**: rails-expert writes minimal passing code
3. **REFACTOR**: Both agents review and optimize
4. Repeat

---

## Agent Tasks

### Task 4.1: PullService - Fetch and Sync (TDD)

#### RED Phase (tdd-orchestrator)

Create `spec/services/sync/pull_service_spec.rb`:

```ruby
require 'rails_helper'

RSpec.describe Sync::PullService do
  let(:service) { described_class.new }
  let(:external_client) { instance_double(ExternalApiClient) }

  before do
    allow(ExternalApiClient).to receive(:new).and_return(external_client)
  end

  describe '#call' do
    context 'when external API returns new todolists' do
      let(:external_data) do
        [
          {'id' => 1, 'name' => 'Shopping', 'updated_at' => 1.hour.ago.iso8601}
        ]
      end

      before do
        allow(external_client).to receive(:fetch_todolists).and_return(external_data)
      end

      it 'creates local TodoList with source_id' do
        expect { service.call }.to change(TodoList, :count).by(1)

        list = TodoList.last
        expect(list.source_id).to eq('1')
        expect(list.name).to eq('Shopping')
      end

      it 'marks as synced' do
        service.call
        expect(TodoList.last.sync_status).to eq('synced')
      end

      it 'records last_synced_at' do
        service.call
        expect(TodoList.last.last_synced_at).to be_present
      end
    end

    context 'when todolist already exists locally' do
      let!(:local_list) { create(:todo_list, source_id: '1', name: 'Old Name', last_synced_at: 2.hours.ago) }
      let(:external_data) do
        [{'id' => 1, 'name' => 'New Name', 'updated_at' => 1.hour.ago.iso8601}]
      end

      before do
        allow(external_client).to receive(:fetch_todolists).and_return(external_data)
      end

      it 'updates existing record (no duplicates)' do
        expect { service.call }.not_to change(TodoList, :count)

        local_list.reload
        expect(local_list.name).to eq('New Name')
      end
    end

    context 'when conflict occurs (both sides modified)' do
      let!(:local_list) do
        create(:todo_list,
          source_id: '1',
          name: 'Local Change',
          updated_at: 30.minutes.ago,
          last_synced_at: 2.hours.ago
        )
      end

      let(:external_data) do
        [{'id' => 1, 'name' => 'External Change', 'updated_at' => 10.minutes.ago.iso8601}]
      end

      before do
        allow(external_client).to receive(:fetch_todolists).and_return(external_data)
      end

      it 'applies last-write-wins (external wins)' do
        service.call
        expect(local_list.reload.name).to eq('External Change')
      end

      it 'logs conflict for review' do
        expect { service.call }.to change(SyncLog, :count).by(1)

        log = SyncLog.last
        expect(log.metadata['conflict']).to be true
      end
    end

    context 'when external API fails' do
      before do
        allow(external_client).to receive(:fetch_todolists).and_raise(ExternalApiClient::ServerError)
      end

      it 'raises error and does not update local data' do
        expect { service.call }.to raise_error(ExternalApiClient::ServerError)
      end

      it 'logs sync failure' do
        begin
          service.call
        rescue ExternalApiClient::ServerError
        end

        log = SyncLog.last
        expect(log.status).to eq('failed')
      end
    end
  end

  describe 'idempotency' do
    it 'same source_id does not create duplicates on retry' do
      external_data = [{'id' => 1, 'name' => 'Test'}]
      allow(external_client).to receive(:fetch_todolists).and_return(external_data)

      service.call
      service.call # retry/duplicate call

      expect(TodoList.where(source_id: '1').count).to eq(1)
    end
  end

  describe 'batch processing' do
    it 'processes todolists in batches of 50' do
      # Test batch logic if implemented
    end
  end
end
```

#### GREEN Phase (rails-expert)

Create `app/services/sync/pull_service.rb`:

```ruby
module Sync
  class PullService
    BATCH_SIZE = ENV.fetch('SYNC_BATCH_SIZE', 50).to_i

    def initialize(client: ExternalApiClient.new)
      @client = client
    end

    def call
      external_todolists = fetch_external_todolists

      external_todolists.each do |external_data|
        sync_todolist(external_data)
      end

      log_success(external_todolists.size)
    rescue => e
      log_failure(e)
      raise
    end

    private

    def fetch_external_todolists
      @client.fetch_todolists
    end

    def sync_todolist(external_data)
      source_id = external_data['id'].to_s
      local_list = TodoList.find_or_initialize_by(source_id: source_id)

      if conflict?(local_list, external_data)
        resolve_conflict(local_list, external_data)
      else
        update_from_external(local_list, external_data)
      end
    end

    def conflict?(local_list, external_data)
      return false if local_list.new_record?
      return false if local_list.last_synced_at.nil?

      local_modified = local_list.updated_at > local_list.last_synced_at
      external_updated_at = Time.parse(external_data['updated_at'])
      external_modified = external_updated_at > local_list.last_synced_at

      local_modified && external_modified
    end

    def resolve_conflict(local_list, external_data)
      # Last-write-wins: compare timestamps
      external_updated_at = Time.parse(external_data['updated_at'])

      if external_updated_at > local_list.updated_at
        update_from_external(local_list, external_data)
        log_conflict(local_list, 'external_wins')
      else
        log_conflict(local_list, 'local_wins')
      end
    end

    def update_from_external(local_list, external_data)
      local_list.assign_attributes(
        name: external_data['name'],
        sync_status: :synced,
        last_synced_at: Time.current
      )

      local_list.save!
    end

    def log_success(count)
      SyncLog.create!(
        operation: :pull,
        resource_type: 'TodoList',
        status: :success,
        metadata: {count: count, timestamp: Time.current}
      )
    end

    def log_failure(error)
      SyncLog.create!(
        operation: :pull,
        resource_type: 'TodoList',
        status: :failed,
        error_message: error.message,
        metadata: {backtrace: error.backtrace.first(5)}
      )
    end

    def log_conflict(list, resolution)
      SyncLog.create!(
        operation: :pull,
        resource_type: 'TodoList',
        resource_id: list.id,
        status: :success,
        metadata: {conflict: true, resolution: resolution}
      )
    end
  end
end
```

#### REFACTOR Phase

- [ ] Extract conflict detection to ConflictResolver
- [ ] Add eager loading for better performance
- [ ] Add instrumentation/metrics
- [ ] Optimize SQL queries

---

### Task 4.2: PushService - Send Local Changes (TDD)

#### RED Phase (tdd-orchestrator)

Create `spec/services/sync/push_service_spec.rb`:

```ruby
require 'rails_helper'

RSpec.describe Sync::PushService do
  let(:service) { described_class.new }
  let(:external_client) { instance_double(ExternalApiClient) }

  before do
    allow(ExternalApiClient).to receive(:new).and_return(external_client)
  end

  describe '#call' do
    context 'with new local todolists (never synced)' do
      let!(:local_list) { create(:todo_list, source_id: nil, name: 'Local') }

      before do
        allow(external_client).to receive(:create_todolist)
          .and_return({'id' => 999, 'name' => 'Local'})
      end

      it 'pushes to external API' do
        service.call
        expect(external_client).to have_received(:create_todolist)
      end

      it 'stores source_id from response' do
        service.call
        expect(local_list.reload.source_id).to eq('999')
      end

      it 'marks as synced' do
        service.call
        expect(local_list.reload.sync_status).to eq('synced')
      end
    end

    context 'with updated local todolists' do
      let!(:local_list) do
        create(:todo_list,
          source_id: '1',
          name: 'Updated Name',
          sync_status: :pending,
          last_synced_at: 1.hour.ago
        )
      end

      before do
        allow(external_client).to receive(:update_todolist)
          .and_return({'id' => 1, 'name' => 'Updated Name'})
      end

      it 'updates external API' do
        service.call
        expect(external_client).to have_received(:update_todolist).with(1, anything)
      end
    end

    context 'with soft-deleted todolists' do
      let!(:local_list) do
        create(:todo_list, source_id: '1', deleted_at: Time.current)
      end

      before do
        allow(external_client).to receive(:delete_todolist)
      end

      it 'hard deletes from external API' do
        service.call
        expect(external_client).to have_received(:delete_todolist).with(1)
      end

      it 'does NOT hard delete locally (kept for 90 days)' do
        service.call
        expect(TodoList.unscoped.find(local_list.id)).to be_present
      end
    end

    context 'batch processing' do
      let!(:lists) { create_list(:todo_list, 100, source_id: nil) }

      before do
        allow(external_client).to receive(:create_todolist)
          .and_return({'id' => 1, 'name' => 'Test'})
      end

      it 'processes in batches of 50' do
        service.call
        # Verify batching logic
      end
    end

    context 'partial failure handling' do
      let!(:list1) { create(:todo_list, source_id: nil, name: 'List 1') }
      let!(:list2) { create(:todo_list, source_id: nil, name: 'List 2') }

      before do
        allow(external_client).to receive(:create_todolist)
          .and_return({'id' => 1, 'name' => 'List 1'})
          .and_raise(ExternalApiClient::ServerError)
      end

      it 'commits successful items even if later ones fail' do
        begin
          service.call
        rescue ExternalApiClient::ServerError
        end

        expect(list1.reload.source_id).to eq('1') # First succeeded
        expect(list2.reload.source_id).to be_nil  # Second failed
      end
    end
  end
end
```

#### GREEN Phase (rails-expert)

Implement `app/services/sync/push_service.rb`

---

### Task 4.3: ConflictResolver Service (TDD)

Extract conflict resolution logic:

```ruby
module Sync
  class ConflictResolver
    def initialize(local_record, external_data)
      @local = local_record
      @external = external_data
    end

    def conflict?
      # Implement conflict detection
    end

    def resolve
      # Implement last-write-wins
    end

    def within_threshold?(seconds = 1)
      # Check if timestamps within 1-second window
    end
  end
end
```

---

### Task 4.4: SyncOrchestrator - Coordinate Workflow (TDD)

```ruby
module Sync
  class Orchestrator
    def perform
      check_circuit_breaker
      pull_sync
      push_sync
      update_metadata
    rescue => e
      handle_error(e)
      raise
    end

    private

    def check_circuit_breaker
      @circuit_breaker = CircuitBreaker.new('external_api')
      raise CircuitBreaker::OpenCircuitError if @circuit_breaker.open?
    end

    def pull_sync
      @circuit_breaker.call do
        PullService.new.call
      end
    end

    def push_sync
      @circuit_breaker.call do
        PushService.new.call
      end
    end
  end
end
```

---

### Task 4.5: Integration Tests (Full Workflow)

Create `spec/integration/bidirectional_sync_spec.rb`:

```ruby
require 'rails_helper'

RSpec.describe 'Bidirectional Sync Workflow', type: :integration do
  let(:external_client) { instance_double(ExternalApiClient) }

  before do
    allow(ExternalApiClient).to receive(:new).and_return(external_client)
  end

  it 'syncs new external todolists to local database' do
    stub_external_fetch_todolists(response: [
      {'id' => 1, 'name' => 'External List', 'updated_at' => Time.current.iso8601}
    ])

    Sync::Orchestrator.new.perform

    expect(TodoList.find_by(source_id: '1')).to be_present
  end

  it 'pushes new local todolists to external API' do
    list = create(:todo_list, source_id: nil, name: 'Local List')

    allow(external_client).to receive(:create_todolist)
      .and_return({'id' => 999, 'name' => 'Local List'})

    Sync::Orchestrator.new.perform

    expect(list.reload.source_id).to eq('999')
  end

  it 'handles full bidirectional sync with conflicts' do
    # Complex integration test
  end
end
```

---

## Phase 4 Completion Checklist

- [ ] PullService fully tested and implemented
- [ ] PushService fully tested and implemented
- [ ] ConflictResolver extracted and tested
- [ ] SyncOrchestrator coordinates workflow
- [ ] 90%+ service test coverage achieved
- [ ] Integration tests passing
- [ ] Idempotency verified
- [ ] Batch operations working
- [ ] Partial failure handling working
- [ ] Git milestone tagged: `v0.4-sync-engine`

---

## Git Commit

```bash
git commit -m "feat(sync): implement bidirectional sync engine with TDD

- Build PullService for external → local sync
- Build PushService for local → external sync
- Extract ConflictResolver for last-write-wins strategy
- Implement SyncOrchestrator to coordinate workflow
- Add comprehensive service and integration tests
- Ensure idempotency via source_id checks
- Implement batch processing and partial failure handling
- Achieve 90%+ service test coverage

References: docs/SYNC_WORKFLOW.md, NOTES.txt:32-106

🤖 Generated with Claude Code"

git tag -a v0.4-sync-engine -m "Phase 4: Sync Engine Complete"
```

---

## Next Phase

Phase 5: Background Jobs & Scheduling (`PHASE_5_TASKS.md`)

---

## Time Tracking

Estimated: 6-7 days
Actual: _____ days
