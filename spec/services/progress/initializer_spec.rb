RSpec.describe Progress::Initializer, type: :service do
  describe '#call' do
    let(:student) { create(:user, :student) }
    let(:course) { create(:course, :published) }
    let(:course_module) { create(:course_module, course: course) }
    let!(:lesson_one) { create(:lesson, course_module: course_module, position: 1, due_offset_days: 2) }
    let!(:lesson_two) { create(:lesson, course_module: course_module, position: 2, due_offset_days: 5) }
    let(:enrollment_time) { Time.zone.parse('2026-04-07 10:00:00') }
    let(:enrollment) { create(:enrollment, user: student, course: course, enrolled_at: enrollment_time) }

    it 'creates progress records for every lesson in the course' do
      described_class.new(enrollment: enrollment).call

      expect(LessonProgress.where(user: student).count).to eq(2)
      expect(LessonProgress.find_by!(user: student, lesson: lesson_one).status).to eq('not_started')
    end

    it 'computes due_at from enrollment date and lesson offset' do
      described_class.new(enrollment: enrollment).call

      progress = LessonProgress.find_by!(user: student, lesson: lesson_two)
      expect(progress.due_at).to eq(enrollment_time + 5.days)
    end

    it 'does not create duplicates when called again' do
      service = described_class.new(enrollment: enrollment)

      expect do
        service.call
        service.call
      end.to change(LessonProgress, :count).by(2)
    end
  end
end