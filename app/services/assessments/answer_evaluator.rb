module Assessments
  class AnswerEvaluator
    attr_reader :selected_choice

    def initialize(question_id:, choice_id:)
      @question = Question.includes(:choices).find(question_id)
      @choice_id = choice_id.to_i
    end

    def call
      @selected_choice = @question.choices.find(@choice_id)

      {
        correct: @selected_choice.is_correct?,
        explanation: @question.explanation
      }
    end
  end
end