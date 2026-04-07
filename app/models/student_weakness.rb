class StudentWeakness < ApplicationRecord
  THRESHOLD = 3

  belongs_to :user

  validates :topic, presence: true, uniqueness: { scope: :user_id }
  validates :error_count, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :critical, -> { where('error_count >= ?', THRESHOLD) }
  scope :recent, -> { order(last_triggered_at: :desc) }
end