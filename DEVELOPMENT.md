# Development Setup

## Git Hooks

This project uses git hooks to maintain code quality and ensure no broken code is committed.

### Installation

Run the setup script to install git hooks:

```bash
./bin/setup-hooks
```

### Pre-commit Hook

The pre-commit hook automatically runs before each commit and performs:

1. **Model Annotations** - Updates schema documentation in model files using `annotate`
2. **Route Annotations** - Updates route comments in controllers using `chusaku`
3. **Test Suite** - Runs the full RSpec test suite

**The commit will be blocked if any tests fail.**

### Manual Execution

You can run these tools manually:

```bash
# Update model annotations
docker compose run --rm web bundle exec annotate --models

# Update route annotations
docker compose run --rm web bundle exec chusaku

# Run tests
docker compose run --rm web bundle exec rspec
```

## Code Documentation

### Model Schema Annotations

All model files include automatic schema documentation at the top showing:
- Table columns with types and constraints
- Database indexes
- Foreign keys

Example:
```ruby
# == Schema Information
#
# Table name: todo_lists
#
#  id             :bigint           not null, primary key
#  name           :string           not null
#  sync_status    :string           default("pending"), not null
#  ...
#
```

These annotations are automatically updated when:
- Running migrations
- Making commits (via pre-commit hook)
- Manually running `bundle exec annotate`

### Route Annotations

Controller files will include route annotations showing which routes map to each action. These are automatically updated by the `chusaku` gem when routes are defined.
