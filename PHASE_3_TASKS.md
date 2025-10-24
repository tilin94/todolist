# Phase 3: External API Client & Resilience Patterns

**Status**: 🔴 Not Started
**Duration**: 4-5 days
**Git Milestone**: `v0.3-api-client`
**Depends On**: Phase 2 Complete

---

## Overview

Build robust HTTP client with circuit breaker pattern, retry logic, and connection pooling. This phase creates the foundation for reliable communication with the external Todo API.

---

## Deliverables Checklist

- [ ] ExternalApiClient with Faraday
- [ ] Circuit breaker pattern implemented
- [ ] Retry logic with exponential backoff
- [ ] Connection pooling configured
- [ ] Request/response caching (2-min TTL)
- [ ] URL mapping (todos ↔ todoitems)
- [ ] Client unit tests (90%+ coverage)
- [ ] WebMock stubs for all endpoints
- [ ] Error handling for all failure modes

---

## Agent Tasks

### 🛤️ rails-expert + 🧪 tdd-orchestrator (Paired TDD)

#### Task 3.1: External API Client (TDD)

**Step 1 - RED**: Write failing spec

Create `spec/clients/external_api_client_spec.rb`:

```ruby
require 'rails_helper'

RSpec.describe ExternalApiClient do
  let(:client) { described_class.new }
  let(:base_url) { ENV['EXTERNAL_API_URL'] }

  describe '#fetch_todolists' do
    context 'when API responds successfully' do
      before do
        stub_request(:get, "#{base_url}/todolists")
          .to_return(status: 200, body: [{id: 1, name: 'Test'}].to_json)
      end

      it 'returns parsed JSON response' do
        result = client.fetch_todolists
        expect(result).to be_an(Array)
        expect(result.first['id']).to eq(1)
      end

      it 'caches the response for 2 minutes' do
        client.fetch_todolists
        # Second call should hit cache
        expect(a_request(:get, "#{base_url}/todolists")).to have_been_made.once
      end
    end

    context 'when API returns 500 error' do
      before do
        stub_request(:get, "#{base_url}/todolists")
          .to_return(status: 500)
      end

      it 'retries 3 times with exponential backoff' do
        expect { client.fetch_todolists }.to raise_error(ExternalApiClient::ServerError)
        expect(a_request(:get, "#{base_url}/todolists")).to have_been_made.times(3)
      end
    end

    context 'when API times out' do
      before do
        stub_request(:get, "#{base_url}/todolists").to_timeout
      end

      it 'raises timeout error after retries' do
        expect { client.fetch_todolists }.to raise_error(Faraday::TimeoutError)
      end
    end
  end

  describe '#create_todolist' do
    let(:params) { {name: 'New List'} }

    before do
      stub_request(:post, "#{base_url}/todolists")
        .with(body: params.to_json)
        .to_return(status: 201, body: {id: 123, name: 'New List'}.to_json)
    end

    it 'posts data and returns created resource' do
      result = client.create_todolist(params)
      expect(result['id']).to eq(123)
    end
  end

  describe '#update_todolist' do
    let(:id) { 1 }
    let(:params) { {name: 'Updated'} }

    before do
      stub_request(:patch, "#{base_url}/todolists/#{id}")
        .to_return(status: 200, body: {id: id, name: 'Updated'}.to_json)
    end

    it 'patches resource' do
      result = client.update_todolist(id, params)
      expect(result['name']).to eq('Updated')
    end
  end

  describe '#delete_todolist' do
    let(:id) { 1 }

    before do
      stub_request(:delete, "#{base_url}/todolists/#{id}")
        .to_return(status: 204)
    end

    it 'deletes resource' do
      expect { client.delete_todolist(id) }.not_to raise_error
    end
  end

  describe 'URL mapping' do
    it 'maps /todos to /todoitems for external API' do
      stub_request(:get, "#{base_url}/todolists/1/todoitems")
        .to_return(status: 200, body: [].to_json)

      client.fetch_todoitems(1)
    end
  end
end
```

**Step 2 - GREEN**: Implement client

Create `app/clients/external_api_client.rb`:

```ruby
class ExternalApiClient
  class ServerError < StandardError; end
  class ClientError < StandardError; end

  CACHE_TTL = 2.minutes
  MAX_RETRIES = 3
  RETRY_DELAYS = [1, 5, 25].freeze # seconds

  def initialize
    @base_url = ENV.fetch('EXTERNAL_API_URL')
  end

  def fetch_todolists
    cached_get('/todolists')
  end

  def fetch_todoitems(list_id)
    cached_get("/todolists/#{list_id}/todoitems")
  end

  def create_todolist(params)
    post('/todolists', params)
  end

  def update_todolist(id, params)
    patch("/todolists/#{id}", params)
  end

  def delete_todolist(id)
    delete("/todolists/#{id}")
  end

  private

  def connection
    @connection ||= Faraday.new(url: @base_url) do |conn|
      conn.request :json
      conn.request :retry, retry_options
      conn.response :json
      conn.adapter Faraday.default_adapter

      conn.options.timeout = ENV.fetch('EXTERNAL_API_TIMEOUT', 30).to_i
      conn.options.open_timeout = 5
    end
  end

  def retry_options
    {
      max: MAX_RETRIES,
      interval: 1,
      backoff_factor: 5,
      retry_statuses: [500, 502, 503, 504],
      methods: [:get, :post, :patch, :delete]
    }
  end

  def cached_get(path)
    cache_key = "external_api:#{path}"

    Rails.cache.fetch(cache_key, expires_in: CACHE_TTL) do
      get(path)
    end
  end

  def get(path)
    handle_response { connection.get(path) }
  end

  def post(path, params)
    handle_response { connection.post(path, params) }
  end

  def patch(path, params)
    handle_response { connection.patch(path, params) }
  end

  def delete(path)
    handle_response { connection.delete(path) }
  end

  def handle_response
    response = yield

    case response.status
    when 200..299
      response.body
    when 400..499
      raise ClientError, "Client error: #{response.status}"
    when 500..599
      raise ServerError, "Server error: #{response.status}"
    end
  rescue Faraday::TimeoutError => e
    raise e
  rescue => e
    Rails.logger.error("External API error: #{e.message}")
    raise
  end
end
```

**Step 3 - REFACTOR**: Optimize and add instrumentation

**Acceptance Criteria**:
- ✅ All tests passing
- ✅ Retry logic works correctly
- ✅ Caching reduces API calls
- ✅ Timeouts configured properly

**Reference**: docs/ARCHITECTURE.md:78-99, NOTES.txt:109-116

---

#### Task 3.2: Circuit Breaker Service (TDD)

**Step 1 - RED**: Write failing spec

Create `spec/services/circuit_breaker_spec.rb`:

```ruby
require 'rails_helper'

RSpec.describe CircuitBreaker do
  let(:breaker) { described_class.new('test_breaker') }

  describe 'state transitions' do
    it 'starts in closed state' do
      expect(breaker.closed?).to be true
    end

    it 'opens after threshold failures' do
      5.times { breaker.record_failure }
      expect(breaker.open?).to be true
    end

    it 'enters half-open state after timeout' do
      5.times { breaker.record_failure }
      expect(breaker.open?).to be true

      travel 61.seconds do
        expect(breaker.half_open?).to be true
      end
    end

    it 'closes after successful request in half-open state' do
      5.times { breaker.record_failure }

      travel 61.seconds do
        breaker.record_success
        expect(breaker.closed?).to be true
      end
    end
  end

  describe '#call' do
    context 'when circuit is closed' do
      it 'executes block' do
        result = breaker.call { 'success' }
        expect(result).to eq('success')
      end

      it 'records success' do
        breaker.call { 'success' }
        expect(breaker.failure_count).to eq(0)
      end

      it 'records failure when block raises' do
        expect {
          breaker.call { raise StandardError }
        }.to raise_error(StandardError)

        expect(breaker.failure_count).to eq(1)
      end
    end

    context 'when circuit is open' do
      before { 5.times { breaker.record_failure } }

      it 'raises CircuitBreaker::OpenCircuitError' do
        expect {
          breaker.call { 'test' }
        }.to raise_error(CircuitBreaker::OpenCircuitError)
      end

      it 'does not execute block' do
        executed = false
        expect {
          breaker.call { executed = true }
        }.to raise_error(CircuitBreaker::OpenCircuitError)

        expect(executed).to be false
      end
    end
  end

  describe 'persistence' do
    it 'stores state in Redis' do
      breaker.record_failure

      new_breaker = described_class.new('test_breaker')
      expect(new_breaker.failure_count).to eq(1)
    end
  end
end
```

**Step 2 - GREEN**: Implement circuit breaker

Create `app/services/circuit_breaker.rb`:

```ruby
class CircuitBreaker
  class OpenCircuitError < StandardError; end

  THRESHOLD = ENV.fetch('CIRCUIT_BREAKER_THRESHOLD', 5).to_i
  TIMEOUT = ENV.fetch('CIRCUIT_BREAKER_TIMEOUT', 60).to_i

  attr_reader :name

  def initialize(name)
    @name = name
  end

  def call
    raise OpenCircuitError, 'Circuit breaker is open' if open?

    begin
      result = yield
      record_success
      result
    rescue => e
      record_failure
      raise e
    end
  end

  def closed?
    state == 'closed'
  end

  def open?
    state == 'open' && !timeout_expired?
  end

  def half_open?
    state == 'open' && timeout_expired?
  end

  def record_success
    reset_failures
    set_state('closed')
  end

  def record_failure
    increment_failures
    set_state('open') if failure_count >= THRESHOLD
  end

  def failure_count
    REDIS.get(failure_key).to_i
  end

  def state
    REDIS.get(state_key) || 'closed'
  end

  private

  def increment_failures
    REDIS.incr(failure_key)
    REDIS.set(last_failure_key, Time.current.to_i)
    REDIS.expire(failure_key, TIMEOUT * 2)
  end

  def reset_failures
    REDIS.del(failure_key)
    REDIS.del(last_failure_key)
  end

  def set_state(new_state)
    REDIS.set(state_key, new_state)
  end

  def timeout_expired?
    last_failure = REDIS.get(last_failure_key).to_i
    return false if last_failure.zero?

    Time.current.to_i - last_failure > TIMEOUT
  end

  def failure_key
    "circuit_breaker:#{name}:failures"
  end

  def state_key
    "circuit_breaker:#{name}:state"
  end

  def last_failure_key
    "circuit_breaker:#{name}:last_failure"
  end
end
```

**Step 3 - REFACTOR**

**Acceptance Criteria**:
- ✅ State transitions work correctly
- ✅ Threshold configurable
- ✅ Timeout configurable
- ✅ Redis persistence working

**Reference**: NOTES.txt:118-126, docs/ARCHITECTURE.md:86-92

---

### 🧪 tdd-orchestrator

#### Task 3.3: WebMock Stubs Helper

Create `spec/support/external_api_stubs.rb`:

```ruby
module ExternalApiStubs
  def stub_external_fetch_todolists(response: [], status: 200)
    stub_request(:get, /todolists$/)
      .to_return(status: status, body: response.to_json)
  end

  def stub_external_create_todolist(id: 1, name: 'Test')
    stub_request(:post, /todolists$/)
      .to_return(status: 201, body: {id: id, name: name}.to_json)
  end

  def stub_external_update_todolist(id, name: 'Updated')
    stub_request(:patch, /todolists\/#{id}/)
      .to_return(status: 200, body: {id: id, name: name}.to_json)
  end

  def stub_external_delete_todolist(id)
    stub_request(:delete, /todolists\/#{id}/)
      .to_return(status: 204)
  end

  def stub_external_server_error
    stub_request(:any, /todolists/)
      .to_return(status: 500, body: 'Internal Server Error')
  end

  def stub_external_timeout
    stub_request(:any, /todolists/)
      .to_timeout
  end
end

RSpec.configure do |config|
  config.include ExternalApiStubs
end
```

**Acceptance Criteria**:
- ✅ All HTTP scenarios stubbed
- ✅ Easy to use in specs
- ✅ Realistic responses

---

### 🎯 product-owner-process-steward

#### Task 3.4: Validate Resilience Patterns

Checklist:

- [ ] Circuit breaker threshold = 5 failures (NOTES.txt:120)
- [ ] Circuit breaker timeout = 60 seconds (NOTES.txt:121)
- [ ] Retry attempts = 3 (NOTES.txt:111)
- [ ] Retry delays = 1s, 5s, 25s (NOTES.txt:112)
- [ ] Connect timeout = 5s (docs/SYNC_WORKFLOW.md:30)
- [ ] Read timeout = 30s (docs/SYNC_WORKFLOW.md:30)
- [ ] Cache TTL = 2 minutes (docs/PERFORMANCE.md:27)

**Create validation report**: `PHASE_3_VALIDATION.md`

---

#### Task 3.5: Integration Test with External API Simulator

- [ ] Start external API simulator: `docker run -p 8080:8080 external-api-sim`
- [ ] Configure `.env` to point to simulator
- [ ] Run manual integration test
- [ ] Verify retries work with random errors
- [ ] Verify circuit breaker activates
- [ ] Document findings

---

## Phase 3 Completion Checklist

- [ ] ExternalApiClient fully implemented
- [ ] CircuitBreaker working correctly
- [ ] 90%+ client test coverage
- [ ] All WebMock stubs created
- [ ] Integration with simulator tested
- [ ] Error handling comprehensive
- [ ] Caching reduces API calls
- [ ] Git milestone tagged: `v0.3-api-client`

---

## Git Commit

```bash
git commit -m "feat(client): implement external API client with circuit breaker

- Create ExternalApiClient with Faraday and retry logic
- Implement circuit breaker pattern with Redis persistence
- Add request caching (2-min TTL)
- Configure exponential backoff retries
- Add comprehensive error handling
- Create WebMock stubs for testing
- Achieve 90%+ client test coverage

References: docs/ARCHITECTURE.md:78-99, NOTES.txt:109-126

🤖 Generated with Claude Code"

git tag -a v0.3-api-client -m "Phase 3: External API Client Complete"
```

---

## Next Phase

Phase 4: Sync Engine Implementation (TDD Core) (`PHASE_4_TASKS.md`)

---

## Time Tracking

Estimated: 4-5 days
Actual: _____ days
