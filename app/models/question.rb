class Question < ApplicationRecord
  enum :question_type, { mcq: 0, code_output: 1 }, validate: true

  belongs_to :lesson, inverse_of: :questions, counter_cache: true
  has_many :choices, dependent: :destroy, inverse_of: :question
  has_many :answers, dependent: :destroy, inverse_of: :question

  validates :body, :topic, :question_type, presence: true
  validates :position, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validate :exactly_one_correct_choice_for_mcq

  def coding_question
    lesson.coding_questions.first
  end

  def choice_optional?
    code_output?
  end

  private

  def exactly_one_correct_choice_for_mcq
    return unless mcq?

    relevant_choices = if choices.loaded? || new_record? || choices.target.any?
                         choices.target.reject(&:marked_for_destruction?)
                       else
                         choices.to_a
                       end

    correct_count = relevant_choices.count(&:is_correct?)
    return if correct_count == 1

    errors.add(:choices, 'must include exactly one correct choice')
  end
end