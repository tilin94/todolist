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
require 'digest'

class ErrorLog < ApplicationRecord
  validates :error_class, presence: true
  validates :error_message, presence: true
  validates :fingerprint, presence: true

  before_validation :generate_fingerprint, if: -> { fingerprint.blank? }
  before_create :set_last_seen_at, if: -> { last_seen_at.blank? }

  enum :severity, { low: 'low', medium: 'medium', high: 'high', critical: 'critical' }, validate: true
  enum :status, { unresolved: 'unresolved', resolved: 'resolved', ignored: 'ignored' }, validate: true

  scope :unresolved, -> { where(status: :unresolved) }
  scope :critical, -> { where(severity: :critical) }
  scope :by_fingerprint, ->(fingerprint) { where(fingerprint: fingerprint) }
  scope :recent, -> { order(last_seen_at: :desc) }

  def increment_occurrence!
    # Use atomic increment to avoid race conditions
    increment!(:occurrence_count)
    touch(:last_seen_at)
  end

  private

  def generate_fingerprint
    content = "#{error_class}:#{error_message}"
    self.fingerprint = Digest::SHA256.hexdigest(content)
  end

  def set_last_seen_at
    self.last_seen_at = Time.current
  end
end
