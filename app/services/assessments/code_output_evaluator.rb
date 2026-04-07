module Assessments
  class CodeOutputEvaluator
    def initialize(coding_question_id:, answer_text:)
      @coding_question = CodingQuestion.find(coding_question_id)
      @answer_text = answer_text.to_s
    end

    def call
      {
        correct: correct_answer?,
        explanation: nil
      }
    end

    private

    def correct_answer?
      case @coding_question.validation_type.to_sym
      when :exact_match
        @answer_text == @coding_question.expected_output.to_s
      when :regex
        Regexp.new(@coding_question.expected_output).match?(@answer_text)
      when :includes
        @answer_text.include?(@coding_question.expected_output.to_s)
      else
        false
      end
    end
  end
end