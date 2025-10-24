# == Schema Information
#
# Table name: error_logs
#
#  id               :bigint           not null, primary key
#  backtrace        :text
#  context          :jsonb
#  error_class      :string
#  error_message    :text
#  fingerprint      :string
#  last_seen_at     :datetime
#  occurrence_count :integer
#  severity         :string
#  status           :string
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
# Indexes
#
#  index_error_logs_on_context              (context) USING gin
#  index_error_logs_on_fingerprint          (fingerprint)
#  index_error_logs_on_last_seen_at         (last_seen_at)
#  index_error_logs_on_severity             (severity)
#  index_error_logs_on_status               (status)
#  index_error_logs_on_status_and_severity  (status,severity)
#
require 'rails_helper'

RSpec.describe ErrorLog, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:error_class) }
    it { should validate_presence_of(:error_message) }
  end

  describe 'enums' do
    it { should define_enum_for(:severity).with_values(low: 'low', medium: 'medium', high: 'high', critical: 'critical').backed_by_column_of_type(:string) }
    it { should define_enum_for(:status).with_values(unresolved: 'unresolved', resolved: 'resolved', ignored: 'ignored').backed_by_column_of_type(:string) }
  end

  describe 'callbacks' do
    describe 'before_validation' do
      it 'generates fingerprint from error_class and error_message' do
        error = build(:error_log, error_class: 'ArgumentError', error_message: 'Invalid argument', fingerprint: nil)
        error.valid?

        expect(error.fingerprint).not_to be_nil
        expect(error.fingerprint).to be_a(String)
      end

      it 'generates same fingerprint for same error' do
        error1 = build(:error_log, error_class: 'RuntimeError', error_message: 'Something failed', fingerprint: nil)
        error1.valid?
        error1.save!

        error2 = build(:error_log, error_class: 'RuntimeError', error_message: 'Something failed', fingerprint: nil)
        error2.valid?

        expect(error2.fingerprint).to eq(error1.fingerprint)
      end

      it 'generates different fingerprint for different errors' do
        error1 = create(:error_log, error_class: 'RuntimeError', error_message: 'First error')
        error2 = build(:error_log, error_class: 'RuntimeError', error_message: 'Second error', fingerprint: nil)
        error2.valid?

        expect(error2.fingerprint).not_to eq(error1.fingerprint)
      end

      it 'does not override manually set fingerprint' do
        custom_fingerprint = 'custom-fingerprint-123'
        error = build(:error_log, fingerprint: custom_fingerprint)
        error.valid?

        expect(error.fingerprint).to eq(custom_fingerprint)
      end
    end
  end

  describe 'scopes' do
    describe '.unresolved' do
      it 'returns only unresolved errors' do
        unresolved_error = create(:error_log, status: :unresolved)
        resolved_error = create(:error_log, status: :resolved)
        ignored_error = create(:error_log, status: :ignored)

        expect(ErrorLog.unresolved).to include(unresolved_error)
        expect(ErrorLog.unresolved).not_to include(resolved_error)
        expect(ErrorLog.unresolved).not_to include(ignored_error)
      end
    end

    describe '.critical' do
      it 'returns only critical errors' do
        critical_error = create(:error_log, severity: :critical)
        high_error = create(:error_log, severity: :high)
        low_error = create(:error_log, severity: :low)

        expect(ErrorLog.critical).to include(critical_error)
        expect(ErrorLog.critical).not_to include(high_error)
        expect(ErrorLog.critical).not_to include(low_error)
      end
    end

    describe '.by_fingerprint' do
      it 'returns errors grouped by fingerprint' do
        fingerprint = 'error-123'
        error1 = create(:error_log, fingerprint: fingerprint)
        error2 = create(:error_log, fingerprint: fingerprint)
        other_error = create(:error_log, fingerprint: 'different-fingerprint')

        result = ErrorLog.by_fingerprint(fingerprint)

        expect(result).to include(error1)
        expect(result).to include(error2)
        expect(result).not_to include(other_error)
      end
    end

    describe '.recent' do
      it 'returns errors ordered by last_seen_at desc' do
        Timecop.freeze do
          old_error = create(:error_log, last_seen_at: 2.hours.ago)
          recent_error = create(:error_log, last_seen_at: 1.hour.ago)
          newest_error = create(:error_log, last_seen_at: Time.current)

          expect(ErrorLog.recent.to_a).to eq([newest_error, recent_error, old_error])
        end
      end
    end
  end

  describe '#increment_occurrence!' do
    it 'increments occurrence_count by 1' do
      error = create(:error_log, occurrence_count: 5)

      expect { error.increment_occurrence! }.to change { error.reload.occurrence_count }.from(5).to(6)
    end

    it 'updates last_seen_at to current time' do
      Timecop.freeze do
        error = create(:error_log, last_seen_at: 1.hour.ago)
        current_time = Time.current

        error.increment_occurrence!
        error.reload

        expect(error.last_seen_at).to be_within(1.second).of(current_time)
      end
    end
  end

  describe 'context storage' do
    it 'stores context as JSONB' do
      context_data = { user_id: 123, request_path: '/api/v1/todos', params: { id: 1 } }
      error = create(:error_log, context: context_data)
      error.reload

      expect(error.context).to eq({ 'user_id' => 123, 'request_path' => '/api/v1/todos', 'params' => { 'id' => 1 } })
    end

    it 'handles nil context' do
      error = create(:error_log, context: nil)
      error.reload

      expect(error.context).to be_nil
    end

    it 'handles empty context' do
      error = create(:error_log, context: {})
      error.reload

      expect(error.context).to eq({})
    end
  end

  describe 'backtrace storage' do
    it 'stores backtrace as text' do
      backtrace = "app/controllers/todos_controller.rb:15:in `create'\napp/controllers/application_controller.rb:5:in `process_action'"
      error = create(:error_log, backtrace: backtrace)

      expect(error.backtrace).to eq(backtrace)
    end

    it 'handles nil backtrace' do
      error = create(:error_log, backtrace: nil)

      expect(error.backtrace).to be_nil
    end
  end

  describe 'default values' do
    it 'sets occurrence_count to 1 by default' do
      error = create(:error_log)

      expect(error.occurrence_count).to eq(1)
    end

    it 'sets status to unresolved by default' do
      error = create(:error_log)

      expect(error.status).to eq('unresolved')
    end

    it 'sets severity to medium by default' do
      error = create(:error_log)

      expect(error.severity).to eq('medium')
    end

    it 'sets last_seen_at to current time on creation' do
      Timecop.freeze do
        error = create(:error_log)

        expect(error.last_seen_at).to be_within(1.second).of(Time.current)
      end
    end
  end
end
