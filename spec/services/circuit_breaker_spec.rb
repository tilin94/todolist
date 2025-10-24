require 'rails_helper'

RSpec.describe CircuitBreaker do
  let(:service_name) { 'external_api' }
  let(:circuit_breaker) { described_class.new(service_name) }
  let(:failure_threshold) { ENV.fetch('CIRCUIT_BREAKER_THRESHOLD', '5').to_i }
  let(:timeout_seconds) { ENV.fetch('CIRCUIT_BREAKER_TIMEOUT', '60').to_i }

  before do
    # Clear any existing circuit breaker state
    described_class.reset_all!
  end

  describe '#call' do
    context 'when circuit is closed (normal operation)' do
      it 'executes the block and returns the result' do
        result = circuit_breaker.call { 'success' }
        expect(result).to eq('success')
      end

      it 'remains closed on successful execution' do
        circuit_breaker.call { 'success' }
        expect(circuit_breaker.state).to eq(:closed)
      end

      it 'increments failure count on exception' do
        expect {
          circuit_breaker.call { raise StandardError, 'failure' }
        }.to raise_error(StandardError)

        expect(circuit_breaker.failure_count).to eq(1)
      end

      it 'resets failure count on success after previous failures' do
        3.times do
          begin
            circuit_breaker.call { raise StandardError }
          rescue StandardError
            # Expected
          end
        end

        expect(circuit_breaker.failure_count).to eq(3)

        circuit_breaker.call { 'success' }
        expect(circuit_breaker.failure_count).to eq(0)
      end

      it 'opens circuit when failure threshold is reached' do
        failure_threshold.times do
          begin
            circuit_breaker.call { raise StandardError }
          rescue StandardError
            # Expected
          end
        end

        expect(circuit_breaker.state).to eq(:open)
      end
    end

    context 'when circuit is open (failing fast)' do
      before do
        # Force circuit open by exceeding failure threshold
        failure_threshold.times do
          begin
            circuit_breaker.call { raise StandardError }
          rescue StandardError
            # Expected
          end
        end
      end

      it 'raises CircuitOpenError without executing the block' do
        expect {
          circuit_breaker.call { 'should not execute' }
        }.to raise_error(CircuitBreaker::CircuitOpenError, /Circuit breaker is OPEN/)
      end

      it 'transitions to half_open after timeout period' do
        Timecop.travel((timeout_seconds + 1).seconds.from_now) do
          # First call after timeout should transition to half_open and execute
          result = circuit_breaker.call { 'recovery attempt' }
          expect(result).to eq('recovery attempt')
          expect(circuit_breaker.state).to eq(:half_open)
        end
      end

      it 'records time when circuit was opened' do
        expect(circuit_breaker.opened_at).to be_within(1.second).of(Time.current)
      end
    end

    context 'when circuit is half_open (testing recovery)' do
      before do
        # Open the circuit
        failure_threshold.times do
          begin
            circuit_breaker.call { raise StandardError }
          rescue StandardError
            # Expected
          end
        end

        # Wait for timeout to transition to half_open
        Timecop.travel((timeout_seconds + 1).seconds.from_now) do
          circuit_breaker.call { 'success' } # This transitions to half_open
        end
      end

      it 'closes circuit on successful execution' do
        circuit_breaker.call { 'success' }
        expect(circuit_breaker.state).to eq(:closed)
        expect(circuit_breaker.failure_count).to eq(0)
      end

      it 'reopens circuit on failed execution' do
        expect {
          circuit_breaker.call { raise StandardError }
        }.to raise_error(StandardError)

        expect(circuit_breaker.state).to eq(:open)
      end
    end
  end

  describe '.for' do
    it 'returns the same instance for the same service name' do
      cb1 = described_class.for('test_service')
      cb2 = described_class.for('test_service')
      expect(cb1).to be(cb2)
    end

    it 'returns different instances for different service names' do
      cb1 = described_class.for('service1')
      cb2 = described_class.for('service2')
      expect(cb1).not_to be(cb2)
    end
  end

  describe '.reset_all!' do
    it 'clears all circuit breaker instances' do
      described_class.for('service1')
      described_class.for('service2')

      described_class.reset_all!

      # After reset, new instances should be created
      cb1_new = described_class.for('service1')
      expect(cb1_new.state).to eq(:closed)
    end
  end

  describe '#state' do
    it 'returns current circuit state' do
      expect(circuit_breaker.state).to eq(:closed)
    end
  end

  describe '#failure_count' do
    it 'returns current failure count' do
      expect(circuit_breaker.failure_count).to eq(0)
    end
  end

  describe '#opened_at' do
    it 'returns nil when circuit is closed' do
      expect(circuit_breaker.opened_at).to be_nil
    end

    it 'returns timestamp when circuit was opened' do
      failure_threshold.times do
        begin
          circuit_breaker.call { raise StandardError }
        rescue StandardError
          # Expected
        end
      end

      expect(circuit_breaker.opened_at).to be_a(Time)
    end
  end

  describe 'thread safety' do
    it 'handles concurrent requests safely' do
      threads = 10.times.map do
        Thread.new do
          circuit_breaker.call { 'success' }
        end
      end

      threads.each(&:join)
      expect(circuit_breaker.state).to eq(:closed)
    end
  end
end
