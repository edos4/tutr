class Answer < ApplicationRecord
  belongs_to :user, inverse_of: :answers
  belongs_to :question, inverse_of: :answers
  belongs_to :choice, optional: true

  validates :is_correct, inclusion: { in: [true, false] }
  validates :answered_at, presence: true
end