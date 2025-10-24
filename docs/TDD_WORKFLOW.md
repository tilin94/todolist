# TDD Workflow

## Test-Driven Development Process

### Red-Green-Refactor Cycle

1. **RED**: Write a failing test
   - Define expected behavior
   - Test should fail for the right reason
   - Run: `docker compose run --rm web bundle exec rspec`

2. **GREEN**: Write minimal code to pass
   - Implement only what's needed
   - Make the test pass quickly
   - Don't worry about perfection yet

3. **REFACTOR**: Improve code quality
   - Remove duplication
   - Improve naming
   - Optimize structure
   - Tests must still pass

### Coverage Requirements

- **Overall Project**: 80% minimum (enforced by SimpleCov)
- **Services**: 90% minimum
- **Models**: 90% minimum
- **Controllers**: 70% minimum
- **Jobs**: 80% minimum

Run coverage report:
```bash
docker compose run --rm web bundle exec rspec
# Report generated in coverage/index.html
```

### Test Organization

```
spec/
├── models/          # Model unit tests
├── services/        # Service object tests
├── requests/        # API endpoint tests
├── jobs/            # Background job tests
├── factories/       # FactoryBot factories
└── support/         # Shared test helpers
```

### Test Writing Guidelines

1. **One assertion per test** (when possible)
2. **Use descriptive names** (describe behavior, not implementation)
3. **Follow AAA pattern**: Arrange, Act, Assert
4. **Use factories** instead of fixtures
5. **Stub external APIs** with WebMock

### Example Test Structure

```ruby
RSpec.describe TodoList, type: :model do
  describe '#sync_with_external_api' do
    context 'when API returns success' do
      before do
        stub_request(:get, "#{ENV['EXTERNAL_API_URL']}/todo_lists/1")
          .to_return(status: 200, body: { data: {} }.to_json)
      end

      it 'updates the synced_at timestamp' do
        todo_list = create(:todo_list)

        expect {
          todo_list.sync_with_external_api
        }.to change { todo_list.reload.synced_at }
      end
    end
  end
end
```

### Running Tests

```bash
# All tests
docker compose run --rm web bundle exec rspec

# Specific file
docker compose run --rm web bundle exec rspec spec/models/todo_list_spec.rb

# Specific line
docker compose run --rm web bundle exec rspec spec/models/todo_list_spec.rb:42

# With coverage
docker compose run --rm web bundle exec rspec

# Parallel execution (future)
docker compose run --rm web bundle exec parallel_rspec spec/
```

### Performance Testing

Use RSpec::Benchmark for performance assertions:

```ruby
it 'performs sync in reasonable time' do
  expect {
    TodoSyncService.new.sync_all
  }.to perform_under(500).ms
end
```

### Database Cleaner Strategy

- **Strategy**: Transaction (faster)
- **Fallback**: Truncation (for features requiring committed data)
- Automatically configured in `spec/rails_helper.rb`

### WebMock Configuration

- All HTTP requests stubbed by default
- localhost allowed for integration tests
- Raise error on unstubbed requests

### Factory Best Practices

1. Keep factories minimal (only required attributes)
2. Use traits for variations
3. Use sequences for unique values
4. Avoid callbacks when possible

Example:
```ruby
FactoryBot.define do
  factory :todo_list do
    sequence(:name) { |n| "Todo List #{n}" }
    user

    trait :with_items do
      after(:create) do |list|
        create_list(:todo_item, 3, todo_list: list)
      end
    end
  end
end
```
