RSpec.describe Progress::CompletionCalculator, type: :service do
  it 'computes progress for a large course in a single query' do
    user = create(:user, :student)
    course = create(:course, :published)
    course_module = create(:course_module, course: course)

    100.times do |index|
      lesson = create(:lesson, course_module: course_module, position: index + 1)
      create(:lesson_progress, user: user, lesson: lesson, status: index < 50 ? :completed : :in_progress, completed_at: index < 50 ? 1.day.ago : nil)
    end

    query_count = count_queries do
      result = described_class.new(user: user, course: course).call
      expect(result).to eq(50)
    end

    expect(query_count).to eq(1)
  end
end