class Course < ApplicationRecord
  enum :target_goal, { build_saas: 0, get_job: 1, earn_income: 2 }, validate: true
  enum :difficulty, { beginner: 0, intermediate: 1, advanced: 2 }, validate: true
  enum :generation_status, { pending: 0, generating: 1, completed: 2, failed: 3 }, default: :pending, validate: true

  belongs_to :creator, class_name: 'User', foreign_key: :created_by_id, inverse_of: :courses
  has_many :course_modules, -> { order(:position) }, dependent: :destroy, inverse_of: :course
  has_many :lessons, through: :course_modules
  has_many :enrollments, dependent: :destroy, inverse_of: :course
  has_many :students, through: :enrollments, source: :user
  has_many :course_purchases, dependent: :destroy, inverse_of: :course
  has_many :purchasers, through: :course_purchases, source: :user
  has_many :certificates, dependent: :destroy, inverse_of: :course
  has_many :vouchers, dependent: :destroy, inverse_of: :course

  validates :title, :description, :outcome, :duration_days, presence: true
  validates :target_goal, :difficulty, :generation_status, presence: true
  validates :duration_days, numericality: { only_integer: true, greater_than: 0 }

  scope :published, -> { where(published: true) }
end