RSpec.describe Adaptive::DifficultyEngine, type: :service do
  let(:user) { create(:user, :student) }
  let(:course) { create(:course, :published, difficulty: :intermediate) }
  let(:course_module) { create(:course_module, course: course) }
  let(:lesson) { create(:lesson, course_module: course_module) }
  let!(:question) { create(:question, lesson: lesson, topic: 'Routing') }

  it 'recommends harder content when accuracy exceeds 90 percent' do
    9.times { create(:answer, :correct, user: user, question: question) }
    create(:answer, :incorrect, user: user, question: question)

    result = described_class.new(user: user, lesson: lesson).call

    expect(result).to include(recommendation: 'harder', adjusted_difficulty: 'advanced')
    expect(DifficultyAdjustment.count).to eq(1)
  end

  it 'recommends easier content when accuracy is below 50 percent over five answers' do
    4.times { create(:answer, :incorrect, user: user, question: question) }
    create(:answer, :correct, user: user, question: question)

    result = described_class.new(user: user, lesson: lesson).call

    expect(result).to include(recommendation: 'easier', adjusted_difficulty: 'beginner')
  end

  it 'returns steady when there is no history' do
    result = described_class.new(user: user, lesson: lesson).call

    expect(result).to include(recommendation: 'steady')
  end
end