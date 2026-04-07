class User < ApplicationRecord
  include Devise::JWT::RevocationStrategies::JTIMatcher

  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :jwt_authenticatable, jwt_revocation_strategy: self

  enum :role, { student: 0, teacher: 1, admin: 2, super_admin: 3 }, default: :student, validate: true
  enum :plan, { free: 0, pro: 1, enterprise: 2 }, default: :free, validate: true
  enum :theme_preference, { system: 0, light: 1, dark: 2 }, default: :system, validate: true

  belongs_to :managed_by, class_name: 'User', optional: true, inverse_of: :managed_users
  has_many :courses,
           foreign_key: :created_by_id,
           inverse_of: :creator,
           dependent: :restrict_with_exception
  has_many :managed_users,
           class_name: 'User',
           foreign_key: :managed_by_id,
           inverse_of: :managed_by,
           dependent: :nullify
  has_many :enrollments, dependent: :destroy, inverse_of: :user
  has_many :enrolled_courses, through: :enrollments, source: :course
  has_many :lesson_progresses, dependent: :destroy, inverse_of: :user
  has_many :answers, dependent: :destroy, inverse_of: :user
  has_many :student_weaknesses, dependent: :destroy, inverse_of: :user
  has_one :streak, dependent: :destroy, inverse_of: :user
  has_many :ai_tutor_logs, dependent: :destroy, inverse_of: :user
  has_many :subscriptions, dependent: :destroy, inverse_of: :user
  has_many :payments, dependent: :destroy, inverse_of: :user
  has_many :course_purchases, dependent: :destroy, inverse_of: :user
  has_many :payment_gateway_settings, foreign_key: :updated_by_id, inverse_of: :updated_by, dependent: :restrict_with_exception
  has_one :skill_profile, dependent: :destroy, inverse_of: :user
  has_many :certificates, dependent: :destroy, inverse_of: :user
  has_many :difficulty_adjustments, dependent: :destroy, inverse_of: :user
  has_many :created_vouchers, class_name: 'Voucher', foreign_key: :created_by_id, inverse_of: :created_by, dependent: :restrict_with_exception
  has_many :voucher_redemptions, dependent: :destroy, inverse_of: :user

  validates :role, :plan, :theme_preference, presence: true
  validates :ai_credits_used, numericality: { greater_than_or_equal_to: 0 }

  def jwt_subject
    id
  end

  def can_create_courses?
    return true if admin? || super_admin?

    teacher? && managed_by&.admin?
  end

  def admin_level?
    admin? || super_admin?
  end

  def can_manage_course?(course)
    return true if admin? || super_admin?

    teacher? && course.created_by_id == id
  end

  def can_view_course_analytics?(course)
    return true if admin_level?

    teacher? && course.created_by_id == id
  end
end
