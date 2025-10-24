require 'faraday'
require 'faraday/retry'

class ExternalApiClient
  class ServerError < StandardError; end
  class ClientError < StandardError; end

  CACHE_TTL = 2.minutes
  MAX_RETRIES = 3
  RETRY_DELAYS = [1, 5, 25].freeze # seconds - exponential backoff

  def initialize
    @base_url = ENV.fetch('EXTERNAL_API_URL', 'http://localhost:8080/api')
    @cache = {}
  end

  # TodoLists endpoints
  def fetch_todolists
    cached_get('todolists')
  end

  def create_todolist(params)
    post('todolists', params)
  end

  def update_todolist(id, params)
    patch("todolists/#{id}", params)
  end

  def delete_todolist(id)
    delete("todolists/#{id}")
  end

  # TodoItems endpoints (URL mapping: todolists/:id/todoitems)
  def fetch_todoitems(list_id)
    cached_get("todolists/#{list_id}/todoitems")
  end

  def create_todoitem(list_id, params)
    post("todolists/#{list_id}/todoitems", params)
  end

  def update_todoitem(list_id, item_id, params)
    patch("todolists/#{list_id}/todoitems/#{item_id}", params)
  end

  def delete_todoitem(list_id, item_id)
    delete("todolists/#{list_id}/todoitems/#{item_id}")
  end

  private

  def connection
    @connection ||= Faraday.new(url: @base_url) do |conn|
      # Request middleware
      conn.request :json # Encode request body as JSON
      conn.request :retry, retry_options

      # Response middleware
      conn.response :json # Decode response body as JSON

      # Adapter
      conn.adapter Faraday.default_adapter

      # Timeouts
      conn.options.timeout = ENV.fetch('EXTERNAL_API_TIMEOUT', '30').to_i # Read timeout
      conn.options.open_timeout = ENV.fetch('EXTERNAL_API_OPEN_TIMEOUT', '5').to_i # Connection timeout
    end
  end

  def retry_options
    {
      max: MAX_RETRIES - 1, # max is number of retries, not total attempts (1 initial + 2 retries = 3 total)
      interval: RETRY_DELAYS[0],
      interval_randomness: 0.5, # Add jitter
      backoff_factor: 5, # Exponential backoff multiplier
      methods: [:get, :post, :patch, :delete], # Retry all methods
      exceptions: [
        Faraday::TimeoutError,
        Faraday::ConnectionFailed,
        'Timeout::Error'
      ],
      retry_block: lambda do |env:, options:, retry_count:, exception:, will_retry_in:|
        Rails.logger.warn("Retry attempt #{retry_count + 1}/#{MAX_RETRIES - 1} for #{env.url}")
      end
    }
  end

  def cached_get(path)
    cache_key = path

    # Check if cached entry exists and hasn't expired
    cached_entry = @cache[cache_key]
    if cached_entry && cached_entry[:expires_at] > Time.current
      return cached_entry[:value]
    end

    # Cache miss or expired - fetch and store with TTL
    result = get(path)
    @cache[cache_key] = {
      value: result,
      expires_at: Time.current + CACHE_TTL
    }
    result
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
    rescue ServerError => e
      if attempt < MAX_RETRIES
        delay = RETRY_DELAYS[attempt - 1]
        Rails.logger.warn("Retry attempt #{attempt}/#{MAX_RETRIES} after #{delay}s delay")
        sleep(delay)
        retry
      else
        Rails.logger.error("Max retries (#{MAX_RETRIES}) exhausted")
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
