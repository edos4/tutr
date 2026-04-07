class Streak < ApplicationRecord
  belongs_to :user, inverse_of: :streak

  validates :user_id, uniqueness: true
end