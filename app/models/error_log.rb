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
