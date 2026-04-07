class CoursePurchase < ApplicationRecord
  belongs_to :user, inverse_of: :course_purchases
  belongs_to :course, inverse_of: :course_purchases

  validates :provider, presence: true
  validates :user_id, uniqueness: { scope: :course_id }
end