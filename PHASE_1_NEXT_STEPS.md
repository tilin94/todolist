# Phase 1: Implementation Instructions for rails-expert

**Status**: Ready to Begin
**Pre-Phase Checklist**: ✅ APPROVED (see reports/PHASE_1_PRE_START.md)
**Date**: 2025-10-23

---

## Overview for rails-expert

You are cleared to begin Phase 1 implementation. All prerequisites have been validated, and all ambiguities have been resolved. This document provides your implementation roadmap.

**CRITICAL**: This is a GREENFIELD project. No Rails app exists yet. You will create it from scratch.

---

## Your Primary Tasks (In Order)

### Task 1.1: Initialize Rails Application

**Current Directory**: `/home/user/crunchloop-challenge`

**WARNING**: We need to handle the existing files carefully. The directory already contains documentation and an external API simulator.

**Approach**:
1. Create a temporary Rails app in a subdirectory
2. Move the Rails files to the root
3. Preserve existing documentation

```bash
# Create Rails app in subdirectory first
rails new crunchloop_sync --database=postgresql --css=tailwind --javascript=esbuild --skip-git

# Move Rails files to root (preserve existing files)
mv crunchloop_sync/* .
mv crunchloop_sync/.[^.]* . 2>/dev/null || true
rmdir crunchloop_sync

# Create Ruby version file
echo "3.2.2" > .ruby-version
```

**Validation**:
- `rails -v` shows 7.1.x
- `ruby -v` shows 3.2.2
- Existing docs/ directory preserved
- Existing docker-compose.yml preserved

---

### Task 1.2: Configure Database

Update `config/database.yml`:

```yaml
default: &default
  adapter: postgresql
  encoding: unicode
  pool: <%= ENV.fetch("RAILS_MAX_THREADS") { 5 } %>
  timeout: 5000
  host: <%= ENV.fetch("DATABASE_HOST", "localhost") %>
  username: <%= ENV.fetch("DATABASE_USER", "postgres") %>
  password: <%= ENV.fetch("DATABASE_PASSWORD", "password") %>

development:
  <<: *default
  database: crunchloop_sync_development

test:
  <<: *default
  database: crunchloop_sync_test

production:
  <<: *default
  url: <%= ENV["DATABASE_URL"] %>
```

**Validation**:
- `rails db:create` succeeds
- Two databases created: crunchloop_sync_development, crunchloop_sync_test

---

### Task 1.3: Add Required Gems

Replace the Gemfile content with comprehensive gem list from PHASE_1_TASKS.md:61-110.

Key gems to include:
- sidekiq ~> 7.2
- faraday ~> 2.7
- rspec-rails ~> 6.1 (development, test)
- factory_bot_rails ~> 6.4 (development, test)
- simplecov (test)
- And all others listed in the task

**Validation**:
- `bundle install` completes without errors
- No version conflicts

---

### Task 1.4: Setup Redis Configuration

Create `config/initializers/redis.rb`:
```ruby
REDIS = Redis.new(
  url: ENV.fetch('REDIS_URL', 'redis://localhost:6379/0'),
  timeout: 5
)
```

Create `config/sidekiq.yml`:
```yaml
:concurrency: 5
:queues:
  - [critical, 5]
  - [default, 3]
  - [low, 1]
```

Create `config/initializers/sidekiq.rb`:
```ruby
Sidekiq.configure_server do |config|
  config.redis = { url: ENV.fetch('REDIS_URL', 'redis://localhost:6379/0') }
end

Sidekiq.configure_client do |config|
  config.redis = { url: ENV.fetch('REDIS_URL', 'redis://localhost:6379/0') }
end
```

---

### Task 1.5: Extend Docker Compose Configuration

**IMPORTANT**: DO NOT replace the existing docker-compose.yml. EXTEND it by adding new services.

The existing file has:
- external-api service (FastAPI simulator)
- crunchloop-network

Add these services to the existing file:
- db (PostgreSQL 15)
- redis (Redis 7.2)
- web (Rails app)
- sidekiq (background jobs)

---

### Task 1.6: Create Environment Files

Create `.env.example` with all variables from PHASE_1_TASKS.md:221-250.

Copy to `.env` and ensure `.env` is in `.gitignore`.

---

## Coordination with Other Agents

After you complete Tasks 1.1-1.6:

### For tdd-orchestrator:
- Rails app ready for RSpec installation (Task 1.7)
- Gemfile has all testing gems
- Ready for `rails generate rspec:install`

### For ui-designer:
- Tailwind CSS gem installed
- Ready for DaisyUI npm installation (Task 1.10)
- Base application layout can be created (Task 1.12)

### For product-owner-process-steward:
- I will validate each task completion
- I will ensure git commits follow conventions
- I will coordinate agent handoffs

---

## Critical Reminders

1. **Preserve Existing Files**:
   - Keep docs/ directory
   - Keep existing docker-compose.yml (extend it)
   - Keep all planning *.md files
   - Keep external_api_with_random_errors/

2. **No Business Logic Yet**:
   - Phase 1 is setup only
   - No models (Phase 2)
   - No services (Phase 4)
   - No controllers except ApplicationController

3. **Git Workflow**:
   - Use conventional commits: feat(setup): message
   - Create meaningful commits for each major task
   - Final commit tags milestone: v0.1-foundation

4. **Docker Validation**:
   - Ensure all services start
   - Test connectivity between services
   - Rails app accessible at localhost:3000

---

## Success Criteria

Before marking Phase 1 complete:

- [ ] Rails server starts without errors
- [ ] Database connection works
- [ ] Redis connection works
- [ ] Sidekiq starts successfully
- [ ] RSpec runs (even with 0 tests)
- [ ] Docker-compose up works
- [ ] All gems installed
- [ ] Environment variables configured
- [ ] Git milestone tagged: v0.1-foundation

---

## Troubleshooting Guide

### Issue: Bundle install fails
**Solution**: Ensure Ruby 3.2.2, try removing Gemfile.lock and retry

### Issue: Rails new fails
**Solution**: Install Rails 7.1 first: `gem install rails -v 7.1`

### Issue: PostgreSQL connection fails
**Solution**: Check pg is running, verify credentials in .env

### Issue: Docker build fails
**Solution**: Check Dockerfile syntax, ensure base image is ruby:3.2.2

### Issue: Existing files conflict
**Solution**: Use --skip flag for rails new, manually merge

---

## Timeline

Estimated time for rails-expert tasks: 4-6 hours

1. Rails initialization: 30 minutes
2. Database configuration: 30 minutes
3. Gem installation: 45 minutes
4. Redis/Sidekiq setup: 30 minutes
5. Docker configuration: 1 hour
6. Environment setup: 30 minutes
7. Testing & validation: 1 hour

---

## Next Agent: tdd-orchestrator

Once you complete your tasks, tdd-orchestrator will:
- Install RSpec (Task 1.7)
- Configure SimpleCov (Task 1.8)
- Document TDD workflow (Task 1.9)

---

**Ready to Begin?**

Start with Task 1.1: Initialize Rails Application

Remember: Quality over speed. Take time to validate each step.

---

**Questions?**

If you encounter any blockers or need clarification, immediately flag them. The product-owner-process-steward (me) is here to help resolve issues quickly.

Good luck! Let's build an excellent foundation for this project.