# Phase 2: Core Data Models & Repository Layer

**Status**: 🔴 Not Started
**Duration**: 3-4 days
**Git Milestone**: `v0.2-models`
**Depends On**: Phase 1 Complete

---

## Overview

Build all database models with comprehensive test coverage. This phase establishes the data layer that the sync engine will use. Follow TDD principles - write tests BEFORE implementation.

---

## Deliverables Checklist

- [ ] TodoList model with validations and associations
- [ ] TodoItem model with validations and associations
- [ ] SyncLog model for audit trail
- [ ] ErrorLog model for error tracking
- [ ] SyncMetadata model for global state
- [ ] All database migrations with proper indexes
- [ ] Model unit tests (95%+ coverage target)
- [ ] Scopes and query methods tested
- [ ] FactoryBot factories for all models

---

## Agent Tasks

### 🛤️ rails-expert + 🧪 tdd-orchestrator (Paired TDD)

#### Task 2.1: TodoList Model (TDD)

**Step 1 - RED**: Write failing spec (`spec/models/todo_list_spec.rb`)

```ruby
require 'rails_helper'

RSpec.describe TodoList, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:name) }
    it { should validate_length_of(:name).is_at_most(255) }
  end

  describe 'associations' do
    it { should have_many(:todo_items).dependent(:destroy) }
  end

  describe 'scopes' do
    describe '.pending_sync' do
      it 'returns records with pending sync status'
      it 'returns records never synced (last_synced_at null)'
    end

    describe '.not_deleted' do
      it 'excludes soft-deleted records'
      it 'includes active records'
    end
  end

  describe 'soft delete' do
    it 'sets deleted_at timestamp when destroyed'
    it 'excludes from default scope after deletion'
  end
end
```

**Step 2 - GREEN**: Create model and migration

```bash
rails generate model TodoList name:string source_id:string last_synced_at:datetime sync_status:string deleted_at:datetime
```

Update migration:
```ruby
class CreateTodoLists < ActiveRecord::Migration[7.1]
  def change
    create_table :todo_lists do |t|
      t.string :name, null: false
      t.string :source_id, index: { unique: true, where: "deleted_at IS NULL" }
      t.datetime :last_synced_at
      t.string :sync_status, default: 'pending', null: false
      t.datetime :deleted_at, index: true

      t.timestamps
    end

    add_index :todo_lists, :sync_status
    add_index :todo_lists, [:sync_status, :deleted_at]
  end
end
```

Update model:
```ruby
class TodoList < ApplicationRecord
  has_many :todo_items, dependent: :destroy

  validates :name, presence: true, length: { maximum: 255 }

  enum :sync_status, { pending: 'pending', synced: 'synced', failed: 'failed' }, validate: true

  scope :pending_sync, -> { where(sync_status: :pending).or(where(last_synced_at: nil)) }
  scope :not_deleted, -> { where(deleted_at: nil) }

  def destroy
    update(deleted_at: Time.current)
  end
end
```

**Step 3 - REFACTOR**: Review and optimize

- [ ] Run migrations: `rails db:migrate`
- [ ] Run tests: `bundle exec rspec spec/models/todo_list_spec.rb`
- [ ] Verify 100% coverage for this model

**Acceptance Criteria**:
- ✅ All tests passing
- ✅ Model matches docs/ARCHITECTURE.md:130-145
- ✅ Proper indexes for performance
- ✅ Soft delete working

**Reference**: docs/ARCHITECTURE.md:129-145

---

#### Task 2.2: TodoItem Model (TDD)

**Step 1 - RED**: Write failing spec

```ruby
require 'rails_helper'

RSpec.describe TodoItem, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:description) }
    it { should validate_presence_of(:todo_list) }
  end

  describe 'associations' do
    it { should belong_to(:todo_list) }
  end

  describe 'scopes' do
    describe '.pending_sync' do
      it 'returns items needing sync'
    end

    describe '.not_deleted' do
      it 'excludes soft-deleted items'
    end

    describe '.completed' do
      it 'returns completed items'
    end

    describe '.incomplete' do
      it 'returns incomplete items'
    end
  end
end
```

**Step 2 - GREEN**: Create model

```bash
rails generate model TodoItem todo_list:references description:text completed:boolean source_id:string last_synced_at:datetime sync_status:string deleted_at:datetime
```

Update migration and model similar to TodoList

**Step 3 - REFACTOR**

- [ ] Run tests
- [ ] Verify coverage
- [ ] Check associations work

**Acceptance Criteria**:
- ✅ All tests passing
- ✅ Matches docs/ARCHITECTURE.md:147-151
- ✅ Foreign key constraint on todo_list_id

**Reference**: docs/ARCHITECTURE.md:147-151

---

#### Task 2.3: SyncLog Model (TDD)

**Purpose**: Audit trail of all sync operations

**Step 1 - RED**: Write spec

```ruby
require 'rails_helper'

RSpec.describe SyncLog, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:operation) }
    it { should validate_presence_of(:resource_type) }
    it { should validate_presence_of(:status) }
  end

  describe 'enums' do
    it { should define_enum_for(:operation).with_values(pull: 'pull', push: 'push', delete: 'delete') }
    it { should define_enum_for(:status).with_values(success: 'success', failed: 'failed', retrying: 'retrying') }
  end

  describe 'scopes' do
    describe '.recent' do
      it 'returns logs ordered by created_at desc'
    end

    describe '.failed' do
      it 'returns failed syncs only'
    end

    describe '.for_resource' do
      it 'returns logs for specific resource type and id'
    end
  end
end
```

**Step 2 - GREEN**: Create model

```bash
rails generate model SyncLog operation:string resource_type:string resource_id:integer status:string error_message:text metadata:jsonb
```

**Step 3 - REFACTOR**

**Acceptance Criteria**:
- ✅ JSONB metadata field for flexible data
- ✅ Indexes on created_at, status
- ✅ Composite index on (status, created_at)

**Reference**: docs/ARCHITECTURE.md:153-170

---

#### Task 2.4: ErrorLog Model (TDD)

**Purpose**: Custom error tracking with fingerprinting

**Step 1 - RED**: Write spec

```ruby
require 'rails_helper'

RSpec.describe ErrorLog, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:error_class) }
    it { should validate_presence_of(:error_message) }
    it { should validate_presence_of(:fingerprint) }
  end

  describe 'scopes' do
    describe '.unresolved' do
      it 'returns errors not marked as resolved'
    end

    describe '.critical' do
      it 'returns critical severity errors'
    end

    describe '.by_fingerprint' do
      it 'groups by fingerprint with occurrence count'
    end
  end

  describe '#increment_occurrence' do
    it 'increments occurrence_count'
    it 'updates last_seen_at'
  end
end
```

**Step 2 - GREEN**: Create model

```bash
rails generate model ErrorLog error_class:string error_message:text backtrace:text fingerprint:string occurrence_count:integer severity:string status:string last_seen_at:datetime context:jsonb
```

**Key Fields**:
- `fingerprint`: Hash of error class + message + top 3 stack frames
- `occurrence_count`: Number of times this error occurred
- `status`: new, resolved, ignored
- `severity`: low, medium, high, critical

**Step 3 - REFACTOR**

**Acceptance Criteria**:
- ✅ Unique index on fingerprint
- ✅ Increment logic tested
- ✅ JSONB context for metadata

**Reference**: docs/ERROR_TRACKING.md:10-28

---

#### Task 2.5: SyncMetadata Model (TDD)

**Purpose**: Key-value store for global sync state

**Step 1 - RED**: Write spec

```ruby
require 'rails_helper'

RSpec.describe SyncMetadata, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:key) }
    it { should validate_uniqueness_of(:key) }
  end

  describe '.get' do
    it 'returns value for key'
    it 'returns default if key not found'
  end

  describe '.set' do
    it 'creates or updates key-value pair'
  end

  describe 'circuit breaker state' do
    it 'stores circuit breaker state'
    it 'retrieves circuit breaker state'
  end
end
```

**Step 2 - GREEN**: Create model

```bash
rails generate model SyncMetadata key:string value:jsonb
```

```ruby
class SyncMetadata < ApplicationRecord
  validates :key, presence: true, uniqueness: true

  def self.get(key, default: nil)
    find_by(key: key)&.value || default
  end

  def self.set(key, value)
    find_or_initialize_by(key: key).update(value: value)
  end
end
```

**Step 3 - REFACTOR**

**Acceptance Criteria**:
- ✅ Unique index on key
- ✅ JSONB value for flexibility
- ✅ Helper methods tested

**Reference**: docs/ARCHITECTURE.md:173-178

---

### 🧪 tdd-orchestrator

#### Task 2.6: Create FactoryBot Factories

Create `spec/factories/todo_lists.rb`:

```ruby
FactoryBot.define do
  factory :todo_list do
    name { Faker::Lorem.sentence(word_count: 3) }
    source_id { Faker::Alphanumeric.alphanumeric(number: 10) }
    sync_status { :pending }
    last_synced_at { nil }
    deleted_at { nil }

    trait :synced do
      sync_status { :synced }
      last_synced_at { 1.hour.ago }
    end

    trait :failed do
      sync_status { :failed }
    end

    trait :deleted do
      deleted_at { Time.current }
    end

    trait :with_items do
      after(:create) do |todo_list|
        create_list(:todo_item, 3, todo_list: todo_list)
      end
    end
  end
end
```

Create factories for:
- [ ] `todo_lists.rb`
- [ ] `todo_items.rb`
- [ ] `sync_logs.rb`
- [ ] `error_logs.rb`
- [ ] `sync_metadata.rb`

**Acceptance Criteria**:
- ✅ All factories create valid records
- ✅ Traits for common scenarios
- ✅ Associations work correctly

---

#### Task 2.7: Integration Tests for Model Relationships

Create `spec/integration/model_associations_spec.rb`:

```ruby
require 'rails_helper'

RSpec.describe 'Model Associations', type: :integration do
  describe 'TodoList -> TodoItems cascade' do
    it 'soft deletes all items when list is soft deleted' do
      list = create(:todo_list, :with_items)
      expect(list.todo_items.count).to eq(3)

      list.destroy

      expect(list.reload.deleted_at).to be_present
      list.todo_items.each do |item|
        expect(item.deleted_at).to be_present
      end
    end
  end

  describe 'Sync logging' do
    it 'creates sync log for model changes'
    # Test that model changes create appropriate sync logs
  end
end
```

**Acceptance Criteria**:
- ✅ Association behaviors tested
- ✅ Cascade deletes work
- ✅ Integration between models verified

---

### 🎯 product-owner-process-steward

#### Task 2.8: Validate Against Documentation

Review checklist:

- [ ] TodoList fields match docs/ARCHITECTURE.md:130-145 exactly
- [ ] TodoItem fields match docs/ARCHITECTURE.md:147-151 exactly
- [ ] SyncLog fields match docs/ARCHITECTURE.md:153-166 exactly
- [ ] ErrorLog matches docs/ERROR_TRACKING.md specifications
- [ ] SyncMetadata matches docs/ARCHITECTURE.md:173-178
- [ ] All indexes from documentation present
- [ ] Field names consistent across docs

**Create validation report**: `PHASE_2_VALIDATION.md`

---

#### Task 2.9: Database Schema Review

- [ ] Run `rails db:schema:dump`
- [ ] Review `db/schema.rb` for correctness
- [ ] Verify all foreign keys present
- [ ] Verify all indexes present
- [ ] Verify null constraints appropriate
- [ ] Check default values match requirements

**Acceptance Criteria**:
- ✅ Schema matches architectural specification
- ✅ No missing constraints or indexes
- ✅ Default values sensible

---

### 🔄 Final Phase 2 Tasks

#### Task 2.10: Run Full Test Suite

```bash
# Run all model tests
bundle exec rspec spec/models

# Run with coverage
COVERAGE=true bundle exec rspec spec/models

# Check coverage report
open coverage/index.html
```

**Coverage Target**: 95%+ for models

**Acceptance Criteria**:
- ✅ All tests passing
- ✅ 95%+ model coverage
- ✅ No warnings or deprecations

---

#### Task 2.11: Database Performance Check

Create `db/seeds.rb` with test data:

```ruby
puts "Seeding database..."

10.times do
  list = TodoList.create!(
    name: Faker::Lorem.sentence,
    source_id: Faker::Alphanumeric.alphanumeric(number: 10),
    sync_status: [:pending, :synced, :failed].sample
  )

  5.times do
    list.todo_items.create!(
      description: Faker::Lorem.paragraph,
      completed: [true, false].sample,
      sync_status: [:pending, :synced].sample
    )
  end
end

puts "Created #{TodoList.count} lists with #{TodoItem.count} items"
```

- [ ] Run seeds: `rails db:seed`
- [ ] Test queries perform well
- [ ] Verify indexes used: `EXPLAIN ANALYZE` in console

**Acceptance Criteria**:
- ✅ Seed data creates successfully
- ✅ Queries use indexes
- ✅ No N+1 queries

---

#### Task 2.12: Git Commit and Tag

```bash
git add .
git commit -m "feat(models): implement all core data models with 95%+ test coverage

- Add TodoList model with soft delete and sync status
- Add TodoItem model with associations
- Add SyncLog model for audit trail
- Add ErrorLog model with fingerprint grouping
- Add SyncMetadata model for key-value storage
- Create comprehensive FactoryBot factories
- Add database indexes for performance
- Achieve 95%+ model test coverage

References: docs/ARCHITECTURE.md, docs/ERROR_TRACKING.md

🤖 Generated with Claude Code"

git tag -a v0.2-models -m "Phase 2: Core Data Models Complete"
```

---

## Phase 2 Completion Checklist

- [ ] All 5 models implemented and tested
- [ ] 95%+ test coverage achieved
- [ ] All migrations run successfully
- [ ] Database schema validated
- [ ] FactoryBot factories working
- [ ] Seeds populate database
- [ ] Scopes and associations working
- [ ] Documentation validated
- [ ] Git milestone tagged: `v0.2-models`

---

## Next Phase

Phase 3: External API Client & Resilience Patterns (`PHASE_3_TASKS.md`)

---

## Time Tracking

Estimated: 3-4 days
Actual: _____ days
Notes: ________________
