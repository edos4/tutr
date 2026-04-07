class LessonProgress < ApplicationRecord
  enum :status, { not_started: 0, in_progress: 1, completed: 2, skipped: 3 }, default: :not_started, validate: true

  belongs_to :user, inverse_of: :lesson_progresses
  belongs_to :lesson, inverse_of: :lesson_progresses

  validates :user_id, uniqueness: { scope: :lesson_id }

  scope :completed, -> { where(status: statuses[:completed]) }
  scope :overdue, -> { where('due_at < ? AND status != ?', Time.current, statuses[:completed]) }
end