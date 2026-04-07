class Enrollment < ApplicationRecord
  enum :goal, { build_saas: 0, get_job: 1, earn_income: 2 }, validate: true
  enum :status, { active: 0, paused: 1, completed: 2, dropped: 3 }, default: :active, validate: true

  belongs_to :user, inverse_of: :enrollments
  belongs_to :course, inverse_of: :enrollments, counter_cache: true
  has_one :voucher_redemption, dependent: :destroy, inverse_of: :enrollment

  validates :enrolled_at, presence: true
  validates :user_id, uniqueness: { scope: :course_id }

  scope :active_only, -> { where(status: statuses[:active]) }
end