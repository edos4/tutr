RSpec.describe Progress::CompletionCalculator, type: :service do
  describe '#call' do
    let(:user) { create(:user, :student) }
    let(:course) { create(:course, :published) }
    let(:course_module) { create(:course_module, course: course) }
    let!(:lesson_one) { create(:lesson, course_module: course_module, position: 1) }
    let!(:lesson_two) { create(:lesson, course_module: course_module, position: 2) }

    it 'returns 0 for empty courses' do
      empty_course = create(:course, :published)

      percentage = described_class.new(user: user, course: empty_course).call

      expect(percentage).to eq(0)
    end

    it 'returns 0 when no lessons are completed' do
      create(:lesson_progress, user: user, lesson: lesson_one, status: :in_progress)
      create(:lesson_progress, user: user, lesson: lesson_two, status: :not_started)

      expect(described_class.new(user: user, course: course).call).to eq(0)
    end

    it 'returns 50 when half of lessons are completed' do
      create(:lesson_progress, :completed, user: user, lesson: lesson_one)
      create(:lesson_progress, user: user, lesson: lesson_two, status: :in_progress)

      expect(described_class.new(user: user, course: course).call).to eq(50)
    end

    it 'returns 100 when all lessons are completed' do
      create(:lesson_progress, :completed, user: user, lesson: lesson_one)
      create(:lesson_progress, :completed, user: user, lesson: lesson_two)

      expect(described_class.new(user: user, course: course).call).to eq(100)
    end

    it 'excludes skipped lessons from the denominator' do
      create(:lesson_progress, :completed, user: user, lesson: lesson_one)
      create(:lesson_progress, user: user, lesson: lesson_two, status: :skipped)

      expect(described_class.new(user: user, course: course).call).to eq(100)
    end
  end
end