RSpec.describe Assessments::AnswerEvaluator, type: :service do
  describe '#call' do
    it 'returns correct for the right choice' do
      question = build(:question, :without_choices, explanation: 'Because it matches the lesson.')
      question.choices.build(body: 'Wrong answer', is_correct: false)
      question.choices.build(body: 'Correct answer', is_correct: true)
      question.save!
      wrong_choice = question.choices.find_by!(body: 'Wrong answer')
      correct_choice = question.choices.find_by!(body: 'Correct answer')

      result = described_class.new(question_id: question.id, choice_id: correct_choice.id).call

      expect(result).to eq(correct: true, explanation: 'Because it matches the lesson.')
      expect(wrong_choice.reload.is_correct).to be(false)
      expect(WebMock).not_to have_requested(:any, /api.openai.com|127\.0\.0\.1:11434/)
    end

    it 'returns incorrect for the wrong choice' do
      question = build(:question, :without_choices, explanation: 'Review the concept and retry.')
      question.choices.build(body: 'Wrong answer', is_correct: false)
      question.choices.build(body: 'Correct answer', is_correct: true)
      question.save!
      wrong_choice = question.choices.find_by!(body: 'Wrong answer')

      result = described_class.new(question_id: question.id, choice_id: wrong_choice.id).call

      expect(result).to eq(correct: false, explanation: 'Review the concept and retry.')
      expect(WebMock).not_to have_requested(:any, /api.openai.com|127\.0\.0\.1:11434/)
    end
  end
end