# DOCKER-FIRST MANDATE - CRITICAL REQUIREMENT

**NEVER RUN RAILS/RUBY COMMANDS LOCALLY**

⚠️ **ABSOLUTE RULE**: ALL Rails, Ruby, bundle, and gem commands MUST run inside Docker containers.

---

## ❌ NEVER DO THIS:

```bash
# ❌ WRONG - Never run locally
rails new myapp
bundle install
rails db:migrate
rails server
rails generate model User
bundle exec rspec
```

---

## ✅ ALWAYS DO THIS:

```bash
# ✅ CORRECT - Always use Docker
docker-compose run --rm web rails new myapp
docker-compose run --rm web bundle install
docker-compose exec web rails db:migrate
docker-compose up web
docker-compose run --rm web rails generate model User
docker-compose run --rm web bundle exec rspec
```

---

## Implementation Strategy

### Phase 1: Docker-First Setup

1. **Create Dockerfile first** (before Rails app)
2. **Create docker-compose.yml** with all services
3. **Initialize Rails app inside Docker container**
4. **All subsequent commands through Docker**

### Docker-Compose Services

Minimum required:

```yaml
services:
  web:
    build: .
    # Rails commands run here

  db:
    image: postgres:15
    # PostgreSQL database

  redis:
    image: redis:7.2
    # Redis for Sidekiq
```

---

## Command Reference

### Initial Setup
```bash
# Build containers
docker-compose build

# Create Rails app INSIDE container
docker-compose run --rm web rails new . --force --database=postgresql

# Install dependencies
docker-compose run --rm web bundle install
```

### Development
```bash
# Database operations
docker-compose exec web rails db:create
docker-compose exec web rails db:migrate
docker-compose exec web rails db:seed

# Generate code
docker-compose run --rm web rails generate model TodoList
docker-compose run --rm web rails generate migration AddIndexes

# Console
docker-compose exec web rails console
```

### Testing
```bash
# Run tests
docker-compose run --rm web bundle exec rspec

# With coverage
docker-compose run --rm -e COVERAGE=true web bundle exec rspec
```

### Running Services
```bash
# Start all services
docker-compose up

# Start specific service
docker-compose up web

# Background mode
docker-compose up -d
```

---

## For All Agents

**rails-expert**: ALL commands through docker-compose
**tdd-orchestrator**: Tests run in Docker only
**ui-designer**: Asset compilation in Docker
**senior-code-reviewer**: Code reviews are file-based (OK)
**product-owner-process-steward**: Validation uses Docker commands

---

## Why Docker-First?

1. **Consistency**: Same environment everywhere
2. **Isolation**: No local Ruby/gems pollution
3. **Reproducibility**: Anyone can run the project
4. **Production parity**: Matches deployment environment
5. **Clean host**: No version conflicts

---

## Emergency Override

**NONE**. There is NO situation where local Rails commands are acceptable.

Even for:
- Quick tests → Use Docker
- One-off commands → Use Docker
- Debugging → Use Docker with `docker-compose exec`
- Installing gems → Use Docker

---

**This is a hard requirement. No exceptions. Ever.**

Last Updated: 2025-10-23
