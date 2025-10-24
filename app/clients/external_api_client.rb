require 'faraday'

class ExternalApiClient
  class ServerError < StandardError; end
  class ClientError < StandardError; end

  CACHE_TTL = 2.minutes
  MAX_RETRIES = 3
  RETRY_DELAYS = [1, 5, 25].freeze # seconds - exponential backoff

  def initialize
    @base_url = ENV.fetch('EXTERNAL_API_URL', 'http://localhost:8080/api')
    @cache = {}
    @cache_mutex = Mutex.new
  end

  # TodoLists endpoints
  def fetch_todolists
    cached_get('todolists')
  end

  def create_todolist(params)
    result = post('todolists', params)
    invalidate_cache('todolists')
    result
  end

  def update_todolist(id, params)
    result = patch("todolists/#{id}", params)
    invalidate_cache('todolists')
    result
  end

  def delete_todolist(id)
    result = delete("todolists/#{id}")
    invalidate_cache('todolists')
    result
  end

  # TodoItems endpoints (URL mapping: todolists/:id/todoitems)
  def fetch_todoitems(list_id)
    cached_get("todolists/#{list_id}/todoitems")
  end

  def create_todoitem(list_id, params)
    result = post("todolists/#{list_id}/todoitems", params)
    invalidate_cache("todolists/#{list_id}/todoitems")
    result
  end

  def update_todoitem(list_id, item_id, params)
    result = patch("todolists/#{list_id}/todoitems/#{item_id}", params)
    invalidate_cache("todolists/#{list_id}/todoitems")
    result
  end

  def delete_todoitem(list_id, item_id)
    result = delete("todolists/#{list_id}/todoitems/#{item_id}")
    invalidate_cache("todolists/#{list_id}/todoitems")
    result
  end

  private

  def connection
    @connection ||= Faraday.new(url: @base_url) do |conn|
      # Request middleware
      conn.request :json # Encode request body as JSON

      # Response middleware
      conn.response :json # Decode response body as JSON

      # Adapter
      conn.adapter Faraday.default_adapter

      # Timeouts
      conn.options.timeout = ENV.fetch('EXTERNAL_API_TIMEOUT', '30').to_i # Read timeout
      conn.options.open_timeout = ENV.fetch('EXTERNAL_API_OPEN_TIMEOUT', '5').to_i # Connection timeout
    end
  end

  def cached_get(path)
    cache_key = path

    # Thread-safe cache check
    @cache_mutex.synchronize do
      # Check if cached entry exists and hasn't expired
      cached_entry = @cache[cache_key]
      if cached_entry && cached_entry[:expires_at] > Time.current
        return cached_entry[:value]
      end
    end

    # Cache miss or expired - fetch and store with TTL
    result = get(path)

    @cache_mutex.synchronize do
      @cache[cache_key] = {
        value: result,
        expires_at: Time.current + CACHE_TTL
      }
    end

    result
  end

  def invalidate_cache(pattern)
    # Thread-safe cache invalidation
    @cache_mutex.synchronize do
      @cache.delete_if { |key, _| key.start_with?(pattern) }
    end
  end

  def get(path)
    with_retry { handle_response { connection.get(path) } }
  end

  def post(path, params)
    with_retry { handle_response { connection.post(path, params) } }
  end

  def patch(path, params)
    with_retry { handle_response { connection.patch(path, params) } }
  end

  def delete(path)
    with_retry { handle_response { connection.delete(path) } }
  end

  def with_retry
    attempt = 0
    begin
      attempt += 1
      yield
    rescue ServerError, Faraday::TimeoutError, Faraday::ConnectionFailed => e
      if attempt < MAX_RETRIES
        delay = RETRY_DELAYS[attempt - 1]
        Rails.logger.warn("Retry attempt #{attempt}/#{MAX_RETRIES} after #{delay}s delay: #{e.class}")
        sleep(delay)
        retry
      else
        Rails.logger.error("Max retries (#{MAX_RETRIES}) exhausted for #{e.class}")
        raise e
      end
    end
  end

  def handle_response
    response = yield

    case response.status
    when 200..299
      # Successful response
      # Return nil for 204 No Content
      response.status == 204 ? nil : response.body
    when 400..499
      # Client error - don't retry
      raise ClientError, "Client error: #{response.status}"
    when 500..599
      # Server error - will be retried by with_retry method
      raise ServerError, "Server error: #{response.status}"
    else
      # Unexpected status
      raise ClientError, "Unexpected status: #{response.status}"
    end
  rescue Faraday::TimeoutError => e
    Rails.logger.error("External API timeout: #{e.message}")
    raise e
  rescue Faraday::ConnectionFailed => e
    Rails.logger.error("External API connection failed: #{e.message}")
    raise e
  rescue ClientError => e
    Rails.logger.error("External API client error: #{e.message}")
    raise e
  rescue => e
    Rails.logger.error("Unexpected external API error: #{e.message}")
    raise e
  end
end
