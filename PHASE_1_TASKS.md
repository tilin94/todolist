# Phase 1: Project Setup & Foundation

**Status**: 🔴 Not Started
**Duration**: 2-3 days
**Git Milestone**: `v0.1-foundation`

---

## Overview

Initialize the Rails 7.1 application with all required dependencies, Docker environment, and CI/CD foundation. This phase establishes the project structure that all subsequent phases will build upon.

---

## Deliverables Checklist

- [ ] Rails 7.1 app initialized with PostgreSQL
- [ ] PostgreSQL, Redis, Sidekiq configured
- [ ] Docker environment working (docker-compose up succeeds)
- [ ] CI/CD pipeline skeleton (GitHub Actions)
- [ ] Development environment documented
- [ ] All required gems installed
- [ ] Testing framework configured (RSpec, FactoryBot, etc.)
- [ ] Frontend framework configured (Tailwind, DaisyUI, Hotwire)
- [ ] Environment variables documented

---

## Agent Tasks

### 🛤️ rails-expert (Primary Agent)

#### Task 1.1: Initialize Rails Application (DOCKER-FIRST!)

⚠️ **CRITICAL**: ALL commands MUST run inside Docker. NEVER run Rails commands locally.

**Step 1: Create Dockerfile FIRST**
- [ ] Create `Dockerfile` with Ruby 3.2.2 base image
- [ ] Create `.dockerignore` file

**Step 2: Create basic docker-compose.yml**
- [ ] Add web service (Rails)
- [ ] Add db service (PostgreSQL 15)
- [ ] Add redis service (Redis 7.2)
- [ ] Configure volumes and networking

**Step 3: Initialize Rails app inside Docker**
- [ ] Run: `docker-compose run --rm web rails new . --force --database=postgresql --css=tailwind --javascript=esbuild`
- [ ] Verify Rails version: `docker-compose run --rm web rails -v` should show 7.1.x
- [ ] Create `.ruby-version` file with Ruby 3.2.2

**Acceptance Criteria**:
- ✅ Rails app starts without errors: `rails server`
- ✅ Database config exists: `config/database.yml`
- ✅ Git repository initialized

---

#### Task 1.2: Configure Database (PostgreSQL 15)
- [ ] Update `config/database.yml` with PostgreSQL 15 settings
- [ ] Add database name: `crunchloop_sync_development`, `crunchloop_sync_test`
- [ ] Configure connection pooling: `pool: 5`
- [ ] Add timeout: `timeout: 5000`

**Acceptance Criteria**:
- ✅ `rails db:create` succeeds
- ✅ PostgreSQL connection works

**Reference**: docs/ARCHITECTURE.md (PostgreSQL configuration)

---

#### Task 1.3: Add Required Gems
Add to `Gemfile`:

```ruby
# Background Jobs
gem 'sidekiq', '~> 7.2'

# HTTP Client
gem 'faraday', '~> 2.7'
gem 'faraday-retry', '~> 2.2'

# Frontend
gem 'tailwindcss-rails', '~> 2.0'
gem 'daisyui', '~> 4.0' # May need separate npm install
gem 'turbo-rails', '~> 1.5'
gem 'stimulus-rails', '~> 1.3'

# Testing
group :development, :test do
  gem 'rspec-rails', '~> 6.1'
  gem 'factory_bot_rails', '~> 6.4'
  gem 'faker', '~> 3.2'
  gem 'pry-rails'
  gem 'pry-byebug'
end

group :test do
  gem 'webmock', '~> 3.19'
  gem 'vcr', '~> 6.2'
  gem 'capybara', '~> 3.39'
  gem 'selenium-webdriver'
  gem 'simplecov', require: false
end

# Performance & Profiling
group :development do
  gem 'rack-mini-profiler'
  gem 'memory_profiler'
  gem 'stackprof'
  gem 'benchmark-ips'
  gem 'benchmark-memory'
end

# Security
gem 'brakeman', group: :development
gem 'bundler-audit', group: :development

# Pagination & Search
gem 'kaminari', '~> 1.2'
gem 'ransack', '~> 4.1'
```

- [ ] Run `bundle install`
- [ ] Verify all gems installed successfully

**Acceptance Criteria**:
- ✅ `bundle install` completes without errors
- ✅ All gems from README.md tech stack present

**Reference**: README.md:320-356 (Tech Stack)

---

#### Task 1.4: Setup Redis Configuration
- [ ] Add Redis config to `config/initializers/redis.rb`:

```ruby
REDIS = Redis.new(
  url: ENV.fetch('REDIS_URL', 'redis://localhost:6379/0'),
  timeout: 5
)
```

- [ ] Configure Sidekiq in `config/sidekiq.yml`:

```yaml
:concurrency: 5
:queues:
  - [critical, 5]
  - [default, 3]
  - [low, 1]
```

- [ ] Add Sidekiq initializer: `config/initializers/sidekiq.rb`

**Acceptance Criteria**:
- ✅ Redis connection works
- ✅ Sidekiq configuration loads without errors

**Reference**: docs/ARCHITECTURE.md:206-213 (Sidekiq config)

---

#### Task 1.5: Create Docker Compose Configuration
Create `docker-compose.yml`:

```yaml
version: '3.8'

services:
  db:
    image: postgres:15-alpine
    volumes:
      - postgres_data:/var/lib/postgresql/data
    environment:
      POSTGRES_PASSWORD: password
      POSTGRES_DB: crunchloop_sync_development
    ports:
      - "5432:5432"

  redis:
    image: redis:7.2-alpine
    ports:
      - "6379:6379"
    volumes:
      - redis_data:/data

  web:
    build: .
    command: bundle exec rails server -b 0.0.0.0
    volumes:
      - .:/app
    ports:
      - "3000:3000"
    depends_on:
      - db
      - redis
    environment:
      DATABASE_URL: postgresql://postgres:password@db:5432/crunchloop_sync_development
      REDIS_URL: redis://redis:6379/0

  sidekiq:
    build: .
    command: bundle exec sidekiq
    volumes:
      - .:/app
    depends_on:
      - db
      - redis
    environment:
      DATABASE_URL: postgresql://postgres:password@db:5432/crunchloop_sync_development
      REDIS_URL: redis://redis:6379/0

volumes:
  postgres_data:
  redis_data:
```

- [ ] Create `Dockerfile` for Rails app
- [ ] Test: `docker-compose up --build`

**Acceptance Criteria**:
- ✅ All services start successfully
- ✅ Rails app accessible at http://localhost:3000
- ✅ Database migrations can run in container

**Reference**: README.md:22-46 (Docker Quick Start)

---

#### Task 1.6: Configure Environment Variables
Create `.env.example`:

```bash
# External API Configuration
EXTERNAL_API_URL=http://localhost/todolists
EXTERNAL_API_TIMEOUT=30

# Sync Settings
SYNC_INTERVAL_MINUTES=5
SYNC_BATCH_SIZE=50
MAX_RETRY_ATTEMPTS=3

# Circuit Breaker
CIRCUIT_BREAKER_THRESHOLD=5
CIRCUIT_BREAKER_TIMEOUT=60

# Data Retention
SOFT_DELETE_RETENTION_DAYS=90
SYNC_LOG_RETENTION_DAYS=30

# Database
DATABASE_URL=postgresql://postgres:password@localhost:5432/crunchloop_sync_development

# Redis
REDIS_URL=redis://localhost:6379/0

# Rails
RAILS_ENV=development
RACK_ENV=development
```

- [ ] Add `dotenv-rails` gem
- [ ] Create `.env` from `.env.example` (gitignored)
- [ ] Document all variables

**Acceptance Criteria**:
- ✅ `.env.example` matches README.md:48-72
- ✅ `.env` in `.gitignore`
- ✅ Environment variables load correctly

**Reference**: README.md:48-72 (Configuration)

---

### 🧪 tdd-orchestrator

#### Task 1.7: Setup RSpec Testing Framework
- [ ] Install RSpec: `rails generate rspec:install`
- [ ] Configure `spec/rails_helper.rb`
- [ ] Configure `spec/spec_helper.rb`
- [ ] Create `spec/support/` directory structure
- [ ] Add FactoryBot configuration
- [ ] Add WebMock configuration
- [ ] Add database_cleaner configuration

**RSpec Configuration** (`spec/rails_helper.rb`):

```ruby
require 'simplecov'
SimpleCov.start 'rails' if ENV['COVERAGE']

RSpec.configure do |config|
  config.include FactoryBot::Syntax::Methods

  config.before(:suite) do
    DatabaseCleaner.clean_with(:truncation)
  end

  config.before(:each) do
    DatabaseCleaner.strategy = :transaction
  end

  config.before(:each, js: true) do
    DatabaseCleaner.strategy = :truncation
  end

  config.before(:each) do
    DatabaseCleaner.start
  end

  config.after(:each) do
    DatabaseCleaner.clean
  end
end
```

**Acceptance Criteria**:
- ✅ `bundle exec rspec` runs (even with 0 tests)
- ✅ RSpec configured correctly
- ✅ Support files load without errors

**Reference**: docs/TESTING.md (Test configuration)

---

#### Task 1.8: Configure SimpleCov for Coverage Enforcement
Create `spec/support/simplecov.rb`:

```ruby
require 'simplecov'

SimpleCov.start 'rails' do
  add_filter '/spec/'
  add_filter '/config/'
  add_filter '/vendor/'

  add_group 'Models', 'app/models'
  add_group 'Services', 'app/services'
  add_group 'Workers', 'app/workers'
  add_group 'Controllers', 'app/controllers'
  add_group 'Clients', 'app/clients'

  minimum_coverage 80
  minimum_coverage_by_file 70
end
```

**Acceptance Criteria**:
- ✅ SimpleCov generates coverage reports
- ✅ 80% minimum enforced
- ✅ Coverage report at `coverage/index.html`

**Reference**: docs/TESTING.md:83-94 (Coverage Enforcement)

---

#### Task 1.9: Document TDD Workflow
Create `docs/TDD_WORKFLOW.md`:

```markdown
# TDD Workflow for Crunchloop Sync Project

## Pragmatic TDD Approach

- **Strict TDD for**: Services, Models, Workers, API Clients (core business logic)
- **Standard Testing for**: Controllers, Views, Helpers (test after implementation)
- **Target Coverage**: 80%+ overall, 90%+ for services/models

## Red-Green-Refactor Cycle

1. **Red**: Write failing test first
2. **Green**: Write minimal code to make test pass
3. **Refactor**: Improve code while keeping tests green

## Example Workflow

For a new service `PullService`:

1. Create `spec/services/sync/pull_service_spec.rb`
2. Write first failing test
3. Run: `bundle exec rspec spec/services/sync/pull_service_spec.rb`
4. Create `app/services/sync/pull_service.rb`
5. Write minimal implementation
6. Run tests until green
7. Refactor and re-run tests
8. Repeat for next behavior
```

**Acceptance Criteria**:
- ✅ TDD workflow documented
- ✅ Examples clear for team

---

### 🎨 ui-designer

#### Task 1.10: Configure Tailwind CSS and DaisyUI
- [ ] Verify Tailwind installed: `tailwindcss-rails` gem present
- [ ] Configure `tailwind.config.js`:

```javascript
module.exports = {
  content: [
    './app/views/**/*.html.erb',
    './app/helpers/**/*.rb',
    './app/javascript/**/*.js',
  ],
  theme: {
    extend: {
      screens: {
        'xs': '320px',
        'sm': '640px',
        'md': '768px',
        'lg': '1024px',
        'xl': '1280px',
      },
    },
  },
  plugins: [
    require('daisyui'),
  ],
  daisyui: {
    themes: ['light', 'dark'],
    base: true,
    utils: true,
  },
}
```

- [ ] Install DaisyUI via npm: `npm install daisyui@4.x`
- [ ] Configure build process

**Acceptance Criteria**:
- ✅ Tailwind CSS compiles without errors
- ✅ DaisyUI components available
- ✅ Responsive breakpoints configured

**Reference**: README.md:328-333 (DaisyUI), NOTES.txt:84-94 (Mobile-first)

---

#### Task 1.11: Setup Hotwire/Turbo Configuration
- [ ] Verify `turbo-rails` gem installed
- [ ] Verify `stimulus-rails` gem installed
- [ ] Configure Turbo in `app/javascript/application.js`
- [ ] Create initial Stimulus controllers directory

**app/javascript/application.js**:

```javascript
import "@hotwired/turbo-rails"
import "./controllers"
```

**Acceptance Criteria**:
- ✅ Turbo loads without errors
- ✅ Stimulus controllers directory created
- ✅ `data-turbo="true"` works on links

**Reference**: docs/ARCHITECTURE.md:222-228 (Hotwire/Turbo)

---

#### Task 1.12: Create Base Application Layout
Create `app/views/layouts/application.html.erb`:

```erb
<!DOCTYPE html>
<html>
  <head>
    <title>Crunchloop Todo Sync</title>
    <meta name="viewport" content="width=device-width,initial-scale=1">
    <%= csrf_meta_tags %>
    <%= csp_meta_tag %>
    <%= stylesheet_link_tag "tailwind", "inter-font", "data-turbo-track": "reload" %>
    <%= stylesheet_link_tag "application", "data-turbo-track": "reload" %>
    <%= javascript_importmap_tags %>
  </head>

  <body>
    <main class="container mx-auto px-4 py-8">
      <%= yield %>
    </main>
  </body>
</html>
```

**Acceptance Criteria**:
- ✅ Layout renders correctly
- ✅ Tailwind classes work
- ✅ Viewport meta tag present (mobile-first)

---

#### Task 1.13: Design Mobile-First Responsive Breakpoints
Document responsive design strategy in `docs/UI_DESIGN_SYSTEM.md`:

```markdown
# UI Design System

## Responsive Breakpoints

- **xs**: 320px+ (Small phones)
- **sm**: 640px+ (Large phones)
- **md**: 768px+ (Tablets)
- **lg**: 1024px+ (Laptops)
- **xl**: 1280px+ (Desktops)

## Mobile-First Approach

All components designed for 320px minimum width first, then progressively enhanced for larger screens.

## Touch Targets

- Minimum: 44px × 44px (WCAG 2.1 AA)
- Recommended: 48px × 48px

## Typography Scale

- Base: 16px
- Mobile headers: 24px, 20px, 18px
- Desktop headers: 32px, 24px, 20px
```

**Acceptance Criteria**:
- ✅ Breakpoints documented
- ✅ Mobile-first strategy clear
- ✅ Accessibility guidelines included

**Reference**: NOTES.txt:84-94 (Mobile-First Design)

---

### 🎯 product-owner-process-steward

#### Task 1.14: Create Project Board Structure
Create `PROJECT_BOARD.md`:

```markdown
# Project Board

## Milestones

- [ ] Phase 1: Project Setup & Foundation (v0.1)
- [ ] Phase 2: Core Data Models (v0.2)
- [ ] Phase 3: External API Client (v0.3)
- [ ] Phase 4: Sync Engine (v0.4)
- [ ] Phase 5: Background Jobs (v0.5)
- [ ] Phase 6: Admin Dashboard Foundation (v0.6)
- [ ] Phase 7: Admin Dashboard Features (v0.7)
- [ ] Phase 8: Performance & Metrics (v0.8)
- [ ] Phase 9: Final Testing & Docs (v1.0)

## Current Sprint: Phase 1

See PHASE_1_TASKS.md
```

**Acceptance Criteria**:
- ✅ All 9 phases documented
- ✅ Clear milestone tracking

---

#### Task 1.15: Validate Environment Variables
- [ ] Compare `.env.example` with README.md:48-72
- [ ] Ensure all required variables present
- [ ] Verify variable names match docs/ARCHITECTURE.md
- [ ] Confirm default values are sensible

**Validation Checklist**:
- ✅ All variables from README present
- ✅ No extra undocumented variables
- ✅ Values match documentation
- ✅ Comments explain purpose

---

#### Task 1.16: Setup Git Hooks
Create `.githooks/commit-msg`:

```bash
#!/bin/bash
# Enforce conventional commit messages

commit_msg_file=$1
commit_msg=$(cat "$commit_msg_file")

pattern="^(feat|fix|docs|test|refactor|perf|chore)(\(.+\))?: .{3,}"

if ! [[ "$commit_msg" =~ $pattern ]]; then
  echo "❌ Invalid commit message format"
  echo "Expected: <type>(<scope>): <description>"
  echo "Types: feat, fix, docs, test, refactor, perf, chore"
  echo "Example: feat(sync): add pull service implementation"
  exit 1
fi
```

- [ ] Create hooks directory
- [ ] Make hooks executable
- [ ] Configure git to use hooks: `git config core.hooksPath .githooks`

**Acceptance Criteria**:
- ✅ Commit message validation works
- ✅ Rejects invalid formats
- ✅ Team understands conventional commits

---

#### Task 1.17: Document Development Setup
Create `DEVELOPMENT.md`:

```markdown
# Development Setup Guide

## Prerequisites

- Ruby 3.2.2
- PostgreSQL 15
- Redis 7.2
- Node.js 18+
- Docker & Docker Compose (optional)

## Quick Start

### Option 1: Docker (Recommended)

1. Clone repository
2. Copy environment file: `cp .env.example .env`
3. Start services: `docker-compose up --build`
4. Setup database: `docker-compose exec web rails db:create db:migrate`
5. Access app: http://localhost:3000

### Option 2: Local Development

1. Install dependencies: `bundle install && npm install`
2. Setup database: `rails db:create db:migrate`
3. Start Redis: `redis-server`
4. Start Sidekiq: `bundle exec sidekiq`
5. Start Rails: `rails server`
6. Access app: http://localhost:3000

## Running Tests

```bash
# Full test suite
bundle exec rspec

# With coverage
COVERAGE=true bundle exec rspec

# Specific file
bundle exec rspec spec/models/todo_list_spec.rb
```

## Code Quality

```bash
# Linting
bundle exec rubocop

# Security scan
bundle exec brakeman

# Dependency audit
bundle exec bundler-audit
```
```

**Acceptance Criteria**:
- ✅ Setup instructions clear
- ✅ Both Docker and local paths documented
- ✅ Common commands included

---

### 🔄 Final Phase 1 Tasks (All Agents)

#### Task 1.18: Verify Complete Setup
- [ ] Rails server starts: `rails server`
- [ ] Database connects: `rails db:migrate:status`
- [ ] Redis connects: Test connection in console
- [ ] Sidekiq starts: `bundle exec sidekiq`
- [ ] Tests run: `bundle exec rspec`
- [ ] Docker works: `docker-compose up`
- [ ] Tailwind compiles: Check CSS output
- [ ] No errors in logs

**Acceptance Criteria**:
- ✅ All services operational
- ✅ No errors or warnings
- ✅ Ready for Phase 2 development

---

#### Task 1.19: Create Initial Git Commit
```bash
git add .
git commit -m "feat(setup): initialize Rails 7.1 app with PostgreSQL, Redis, Sidekiq

- Setup Rails 7.1 with PostgreSQL 15 database
- Configure Redis and Sidekiq for background jobs
- Add Tailwind CSS, DaisyUI, and Hotwire
- Configure RSpec, FactoryBot, WebMock, SimpleCov
- Create Docker development environment
- Setup environment variables and configuration
- Configure 80% test coverage enforcement
- Document development setup and TDD workflow

🤖 Generated with Claude Code"
```

- [ ] Create commit with proper message
- [ ] Tag milestone: `git tag -a v0.1-foundation -m "Phase 1: Project Setup Complete"`
- [ ] Push to repository (if remote configured)

**Acceptance Criteria**:
- ✅ Clean git commit
- ✅ Milestone tagged
- ✅ Conventional commit format

---

## Phase 1 Completion Checklist

Before moving to Phase 2, verify:

- [ ] All 19 tasks complete
- [ ] Rails app runs without errors
- [ ] Docker environment working
- [ ] Tests run successfully (even with 0 tests)
- [ ] All documentation created
- [ ] Git milestone tagged: `v0.1-foundation`
- [ ] `.env` configured (gitignored)
- [ ] `.env.example` committed
- [ ] README accurate
- [ ] Team can setup development environment

---

## Next Phase

Once Phase 1 is complete:
1. Update `PROJECT_PLAN.md` status to ✅ Complete
2. Begin `PHASE_2_TASKS.md` (Core Data Models & Repository Layer)
3. Create feature branch: `feature/phase-2-models`

---

## Troubleshooting

### Common Issues

**Issue**: Bundle install fails
**Solution**: Check Ruby version: `ruby -v` should be 3.2.2

**Issue**: Database connection error
**Solution**: Verify PostgreSQL running: `pg_isready`

**Issue**: Redis connection error
**Solution**: Verify Redis running: `redis-cli ping`

**Issue**: Tailwind not compiling
**Solution**: Check `tailwindcss:build` process, verify config

**Issue**: Docker services won't start
**Solution**: Check ports not in use: `lsof -i :3000`, `lsof -i :5432`

---

## Time Tracking

Estimated: 2-3 days
Actual: _____ days
Notes: ________________
