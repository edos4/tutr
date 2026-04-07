RSpec.describe Accountability::ScheduleChecker, type: :service do
  describe '#call' do
    let(:student) { create(:user, :student) }
    let(:course) { create(:course, :published) }
    let(:course_module) { create(:course_module, course: course) }
    let!(:lesson_one) { create(:lesson, course_module: course_module, position: 1, due_offset_days: 1) }
    let!(:lesson_two) { create(:lesson, course_module: course_module, position: 2, due_offset_days: 2) }
    let!(:enrollment) { create(:enrollment, user: student, course: course, enrolled_at: 5.days.ago) }

    it 'returns behind_schedule false when all lessons are on track' do
      create(:lesson_progress, :completed, user: student, lesson: lesson_one, due_at: 4.days.ago)
      create(:lesson_progress, user: student, lesson: lesson_two, status: :in_progress, due_at: 1.day.from_now)

      result = described_class.new(user: student, course: course).call

      expect(result[:behind_schedule]).to be(false)
      expect(result[:overdue_count]).to eq(0)
      expect(enrollment.reload.behind_schedule).to be(false)
    end

    it 'returns behind_schedule true with overdue count and days behind' do
      create(:lesson_progress, user: student, lesson: lesson_one, status: :in_progress, due_at: 4.days.ago)
      create(:lesson_progress, user: student, lesson: lesson_two, status: :not_started, due_at: 2.days.ago)

      result = described_class.new(user: student, course: course).call

      expect(result[:behind_schedule]).to be(true)
      expect(result[:overdue_count]).to eq(2)
      expect(result[:days_behind]).to eq(4)
      expect(result[:projected_completion_date]).to be_a(Date)
      expect(enrollment.reload.behind_schedule).to be(true)
    end

    it 'handles zero-progress enrollments' do
      result = described_class.new(user: student, course: course).call

      expect(result[:projected_completion_date]).to eq(Date.current + 2)
    end
  end
end