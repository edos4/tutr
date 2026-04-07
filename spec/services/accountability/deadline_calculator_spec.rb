RSpec.describe Accountability::DeadlineCalculator, type: :service do
  describe '#call' do
    let(:course) { create(:course, :published) }
    let(:course_module) { create(:course_module, course: course) }
    let!(:lesson_one) { create(:lesson, course_module: course_module, due_offset_days: 2) }
    let!(:lesson_two) { create(:lesson, course_module: course_module, due_offset_days: 5) }
    let(:enrollment) { create(:enrollment, course: course, enrolled_at: Time.zone.parse('2026-04-01 10:00:00')) }

    it 'computes due_at as enrolled_at plus due_offset_days for a lesson' do
      due_at = described_class.new(enrollment: enrollment, lesson: lesson_one).call

      expect(due_at).to eq(enrollment.enrolled_at + 2.days)
    end

    it 'bulk computes deadlines for all lessons in a course' do
      deadlines = described_class.new(enrollment: enrollment, course: course).call

      expect(deadlines).to eq(
        lesson_one.id => enrollment.enrolled_at + 2.days,
        lesson_two.id => enrollment.enrolled_at + 5.days
      )
    end

    it 'returns nil for a lesson without due_offset_days' do
      lesson_two.update!(due_offset_days: nil)

      expect(described_class.new(enrollment: enrollment, lesson: lesson_two).call).to be_nil
    end
  end
end