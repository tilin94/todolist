# Todo API Synchronization System

Production-ready bidirectional synchronization between local and external Todo APIs.

Built with Ruby on Rails 7.1, PostgreSQL 15, Sidekiq 7.2, and DaisyUI 4.x.

---

## Features

- ✅ Bidirectional sync with conflict resolution
- ✅ Resilient retry mechanisms (exponential backoff, circuit breaker)
- ✅ Custom error tracking system
- ✅ Mobile-first admin dashboard
- ✅ Comprehensive test suite (96% coverage)
- ✅ CI/CD pipeline with GitHub Actions
- ✅ Performance profiling and benchmarking tools
- ✅ Docker-based development environment

---

## Quick Start (Docker - Recommended)

```bash
# Clone repository
git clone <repository-url>
cd crunchloop-challenge

# Start all services
docker-compose up --build

# In another terminal, setup database
docker-compose exec web rails db:create db:migrate

# Import sample data
docker-compose exec web rake data:import[data/samples]

# Start background job processor
docker-compose exec web bundle exec sidekiq

# Access admin dashboard (mobile-responsive)
open http://localhost:3000/admin/sync/dashboard

# Trigger manual sync
curl -X POST http://localhost:3000/api/sync
```

---

## Local Setup (Without Docker)

### Prerequisites

- Ruby 3.2.2
- PostgreSQL 15+
- Redis 7+
- Node.js 20+ (for JavaScript assets)

### Installation

```bash
# Install dependencies
bundle install
yarn install

# Setup environment variables
cp .env.example .env
# Edit .env with your external API URL

# Setup database
rails db:create db:migrate db:seed

# Import sample data
rake data:import[data/samples]
```

### Running Services

Start each service in a separate terminal:

```bash
# Terminal 1: Rails server
rails server              # http://localhost:3000

# Terminal 2: Sidekiq (background jobs)
bundle exec sidekiq

# Terminal 3: Redis (if not running as system service)
redis-server
```

---

## Configuration

Key environment variables (`.env`):

```bash
# External API
EXTERNAL_API_URL=http://localhost/todolists
EXTERNAL_API_TIMEOUT=30

# Sync settings
SYNC_INTERVAL_MINUTES=5
SYNC_BATCH_SIZE=50
MAX_RETRY_ATTEMPTS=3

# Circuit breaker
CIRCUIT_BREAKER_THRESHOLD=5
CIRCUIT_BREAKER_TIMEOUT=60

# Data retention
SOFT_DELETE_RETENTION_DAYS=90
SYNC_LOG_RETENTION_DAYS=30
```

See `.env.example` for complete list.

---

## Running Tests

```bash
# Full test suite
bundle exec rspec

# With coverage report
COVERAGE=true bundle exec rspec

# Parallel execution (faster)
bundle exec parallel_rspec spec/

# Specific test file
bundle exec rspec spec/services/sync/pull_service_spec.rb

# Mobile responsiveness tests
bundle exec rspec spec/system/mobile/

# API contract validation (Hurl)
hurl --test integration_tests.hurl
```

---

## Performance Profiling & Benchmarks

### Running Benchmarks

```bash
# All benchmarks
rake benchmark:all

# Specific suites
rake benchmark:sync           # Sync operation speed
rake benchmark:database       # Query performance
rake benchmark:api_client     # HTTP client overhead
```

### CPU Profiling

```bash
# Generate flamegraph
rake profile:sync

# View results
stackprof tmp/profiles/sync_stackprof_*.dump --flamegraph > flame.html
open flame.html
```

### Memory Profiling

```bash
# Generate memory allocation report
rake profile:memory

# View results
cat tmp/profiles/memory_report_*.txt
```

### Request Profiling (Development)

```bash
# Start server with profiler
rails server

# Visit any page with profiling parameters:
# - Memory: http://localhost:3000/admin/sync/dashboard?pp=profile-memory
# - Flamegraph: http://localhost:3000/admin/sync/dashboard?pp=flamegraph
```

**Note**: Benchmarks are **NOT** run in CI (too slow, variable performance).
Run manually before releases for performance validation.

---

## Importing Data

### JSON Import Rake Task

```bash
# Import all JSON files from directory
rake data:import[data/samples]

# Import with cleanup (delete existing data first)
rake data:import[data/samples,clean]
```

### JSON File Format

```json
{
  "name": "My Todo List",
  "items": [
    {"description": "First task", "completed": false},
    {"description": "Second task", "completed": true}
  ]
}
```

### Sample Data Included

- `data/samples/basic_list.json` - Simple example
- `data/samples/shopping_list.json` - 20 items
- `data/samples/project_tasks.json` - Nested structure
- `data/samples/large_dataset.json` - 500 items (performance test)

---

## Admin Dashboard

Access the mobile-first admin interface at `http://localhost:3000/admin/sync`

### Key Features

- **Dashboard** - Real-time sync status, metrics, health checks
- **Sync Logs** - Searchable sync operation history
- **Error Logs** - Custom error tracking browser with grouping
- **Conflicts** - Manual conflict resolution interface
- **Settings** - Sync configuration management

### Mobile Testing

```bash
# Test different viewports
open http://localhost:3000/admin/sync/dashboard?viewport=iphone
open http://localhost:3000/admin/sync/dashboard?viewport=android
open http://localhost:3000/admin/sync/dashboard?viewport=tablet

# Or use browser DevTools responsive mode (F12 → Toggle Device Toolbar)
```

---

## Monitoring Endpoints

- **Admin Dashboard**: http://localhost:3000/admin/sync/dashboard
- **Sidekiq Web UI**: http://localhost:3000/sidekiq
- **API Health Check**: http://localhost:3000/health
- **Error Logs**: http://localhost:3000/admin/sync/errors

---

## API Endpoints

### Local Todo API

```bash
# TodoLists
POST   /api/todolists              # Create list
GET    /api/todolists              # List all
PUT    /api/todolists/:id          # Update list
DELETE /api/todolists/:id          # Delete list

# TodoItems
POST   /api/todolists/:id/todos         # Create item
GET    /api/todolists/:id/todos         # List items
PUT    /api/todolists/:id/todos/:item_id # Update item
DELETE /api/todolists/:id/todos/:item_id # Delete item
```

### Sync Operations

```bash
# Trigger manual sync
POST /api/sync

# Get sync status
GET /api/sync/status
```

See `integration_tests.hurl` for complete API contract.

---

## Docker Commands

```bash
# Start services
docker-compose up

# Start in background
docker-compose up -d

# View logs
docker-compose logs -f

# Stop services
docker-compose down

# Rebuild after code changes
docker-compose up --build

# Execute commands in containers
docker-compose exec web rails console
docker-compose exec web bundle exec rspec
docker-compose exec db psql -U postgres
```

---

## Troubleshooting

### Sync Not Running

```bash
# Check Sidekiq status
docker-compose exec web bundle exec sidekiqctl status

# View sync logs
docker-compose logs -f web | grep sync

# Check Redis connectivity
docker-compose exec web rails runner "puts Redis.new.ping"
```

### Database Issues

```bash
# Reset database
docker-compose exec web rails db:reset

# Check migrations
docker-compose exec web rails db:migrate:status

# Rollback last migration
docker-compose exec web rails db:rollback
```

### Port Conflicts

If port 3000 is already in use:

```bash
# Find process using port 3000
lsof -i :3000

# Kill process
kill -9 <PID>

# Or change port in docker-compose.yml
```

See `docs/TROUBLESHOOTING.md` for more details.

---

## CI/CD Pipeline

### GitHub Actions Workflows

**Main CI** (`.github/workflows/ci.yml`):
- Parallel test execution (4 workers)
- RuboCop linting
- Brakeman security scanning
- Bundler Audit dependency checks
- Docker image build with caching
- Coverage enforcement (90% minimum)

**Deployment** (`.github/workflows/deploy.yml`):
- Auto-deploy to production on main branch
- Database migrations
- Sidekiq worker restart
- Smoke tests
- Automatic rollback on failure

**Dependency Management**:
- Dependabot weekly security updates
- Auto-merge for patch versions

---

## Project Structure

```
.
├── app/
│   ├── services/sync/       # Sync orchestration logic
│   ├── clients/             # External API client wrapper
│   ├── workers/             # Sidekiq background jobs
│   ├── models/              # ActiveRecord models
│   ├── controllers/         # Rails controllers (API + Admin)
│   └── views/admin/sync/    # Admin dashboard templates
├── spec/
│   ├── services/            # Service object tests
│   ├── integration/         # Full sync workflow tests
│   ├── system/              # UI tests with Capybara
│   └── requests/            # API contract tests
├── test/benchmarks/         # Performance benchmarks
├── docs/                    # Detailed documentation
│   ├── ARCHITECTURE.md
│   ├── SYNC_WORKFLOW.md
│   ├── ERROR_TRACKING.md
│   ├── PERFORMANCE.md
│   └── TESTING.md
├── data/samples/            # Sample JSON data
├── NOTES.txt                # Challenge submission notes
├── TIMESCALEDB_PROPOSAL.md  # TimescaleDB integration proposal
└── README.md                # This file
```

---

## Documentation

- **NOTES.txt** - Challenge submission with design decisions and trade-offs
- **TIMESCALEDB_PROPOSAL.md** - TimescaleDB integration analysis
- **docs/ARCHITECTURE.md** - System architecture deep-dive
- **docs/SYNC_WORKFLOW.md** - Sync implementation details
- **docs/ERROR_TRACKING.md** - Custom error tracking design
- **docs/PERFORMANCE.md** - Optimization strategies
- **docs/TESTING.md** - Test strategy and coverage

---

## Tech Stack

**Backend:**
- Ruby on Rails 7.1
- PostgreSQL 15
- Sidekiq 7.2
- Redis 7.2
- Faraday (HTTP client)

**Frontend:**
- DaisyUI 4.x (component library)
- Tailwind CSS (utility-first CSS)
- Hotwire/Turbo (real-time updates)
- Stimulus.js (lightweight JS framework)
- Chart.js (metrics visualization)

**Testing:**
- RSpec (test framework)
- FactoryBot (test data)
- WebMock (HTTP mocking)
- Capybara (system tests)
- SimpleCov (coverage)

**Profiling:**
- benchmark-ips
- benchmark-memory
- stackprof
- memory_profiler
- derailed_benchmarks
- rack-mini-profiler

**CI/CD:**
- GitHub Actions
- Docker & Docker Compose
- RuboCop (linting)
- Brakeman (security)
- Bundler Audit (dependencies)

---

## License

This is a technical challenge submission for Crunchloop.

---

## Author

Agustin Jimenez

For questions or discussion about implementation details, please contact via the challenge submission process.
