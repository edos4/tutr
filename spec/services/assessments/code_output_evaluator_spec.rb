RSpec.describe Assessments::CodeOutputEvaluator, type: :service do
  describe '#call' do
    it 'accepts an exact match' do
      coding_question = create(:coding_question, validation_type: :exact_match, expected_output: '4')

      result = described_class.new(coding_question_id: coding_question.id, answer_text: '4').call

      expect(result[:correct]).to be(true)
    end

    it 'rejects an exact mismatch' do
      coding_question = create(:coding_question, validation_type: :exact_match, expected_output: '4')

      result = described_class.new(coding_question_id: coding_question.id, answer_text: '5').call

      expect(result[:correct]).to be(false)
    end

    it 'matches a regex pattern' do
      coding_question = create(:coding_question, validation_type: :regex, expected_output: '^hello\\s+world$')

      result = described_class.new(coding_question_id: coding_question.id, answer_text: 'hello world').call

      expect(result[:correct]).to be(true)
    end

    it 'rejects a non-matching regex pattern' do
      coding_question = create(:coding_question, validation_type: :regex, expected_output: '^hello\\s+world$')

      result = described_class.new(coding_question_id: coding_question.id, answer_text: 'goodbye world').call

      expect(result[:correct]).to be(false)
    end

    it 'accepts when expected text is included' do
      coding_question = create(:coding_question, validation_type: :includes, expected_output: 'ready')

      result = described_class.new(coding_question_id: coding_question.id, answer_text: 'system ready to launch').call

      expect(result[:correct]).to be(true)
    end
  end
end