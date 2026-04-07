class CodingQuestion < ApplicationRecord
  enum :validation_type, { exact_match: 0, regex: 1, includes: 2 }, prefix: true, validate: true

  belongs_to :lesson, inverse_of: :coding_questions

  validates :prompt, :expected_output, :validation_type, presence: true
  validates :language, presence: true
end