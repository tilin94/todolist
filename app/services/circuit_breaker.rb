class CircuitBreaker
  class CircuitOpenError < StandardError; end

  attr_reader :service_name, :state, :failure_count, :opened_at

  STATES = [:closed, :open, :half_open].freeze

  def initialize(service_name, failure_threshold: nil, timeout: nil)
    @service_name = service_name
    @failure_threshold = failure_threshold || ENV.fetch('CIRCUIT_BREAKER_THRESHOLD', '5').to_i
    @timeout = timeout || ENV.fetch('CIRCUIT_BREAKER_TIMEOUT', '60').to_i
    @state = :closed
    @failure_count = 0
    @opened_at = nil
    @mutex = Mutex.new
  end

  def call(&block)
    @mutex.synchronize do
      case @state
      when :closed
        execute_closed(&block)
      when :open
        execute_open(&block)
      when :half_open
        execute_half_open(&block)
      end
    end
  end

  class << self
    def for(service_name)
      @instances ||= {}
      @instances[service_name] ||= new(service_name)
    end

    def reset_all!
      @instances = {}
    end
  end

  private

  def execute_closed(&block)
    begin
      result = block.call
      reset_failure_count
      result
    rescue => e
      increment_failure_count
      open_circuit if @failure_count >= @failure_threshold
      raise e
    end
  end

  def execute_open(&block)
    if timeout_expired?
      transition_to_half_open
      # Execute in half_open but don't close yet (cautious recovery)
      begin
        result = block.call
        # Success but stay in half_open for cautious recovery
        result
      rescue => e
        open_circuit
        raise e
      end
    else
      raise CircuitOpenError, "Circuit breaker is OPEN for #{@service_name}"
    end
  end

  def execute_half_open(&block)
    begin
      result = block.call
      # Close circuit only when already in half_open (second success)
      close_circuit
      result
    rescue => e
      open_circuit
      raise e
    end
  end

  def increment_failure_count
    @failure_count += 1
    Rails.logger.warn("Circuit breaker #{@service_name}: failure count = #{@failure_count}/#{@failure_threshold}")
  end

  def reset_failure_count
    @failure_count = 0
  end

  def open_circuit
    @state = :open
    @opened_at = Time.current
    Rails.logger.error("Circuit breaker #{@service_name}: state = OPEN")
  end

  def close_circuit
    @state = :closed
    @opened_at = nil
    reset_failure_count
    Rails.logger.info("Circuit breaker #{@service_name}: state = CLOSED")
  end

  def transition_to_half_open
    @state = :half_open
    Rails.logger.info("Circuit breaker #{@service_name}: state = HALF_OPEN (recovery attempt)")
  end

  def timeout_expired?
    @opened_at && (Time.current - @opened_at) >= @timeout
  end
end
