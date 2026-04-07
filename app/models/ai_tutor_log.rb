class AiTutorLog < ApplicationRecord
  enum :status, { pending: 0, completed: 1, failed: 2 }, default: :pending, validate: true

  belongs_to :user, inverse_of: :ai_tutor_logs
  belongs_to :lesson, optional: true

  validates :prompt, presence: true

  scope :pending, -> { where(status: statuses[:pending]) }
  scope :for_month, ->(time = Time.current) { where(created_at: time.beginning_of_month..time.end_of_month) }
end