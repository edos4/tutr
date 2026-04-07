class DifficultyAdjustment < ApplicationRecord
  belongs_to :user, inverse_of: :difficulty_adjustments
  belongs_to :lesson, inverse_of: :difficulty_adjustments

  validates :original_difficulty, :adjusted_difficulty, :reason, :adjusted_at, presence: true
end