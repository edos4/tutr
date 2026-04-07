RSpec.describe Enrollments::Enroller, type: :service do
  describe '#call' do
    let(:user) { create(:user, :student) }
    let(:course) { create(:course, :published) }
    let!(:course_module) { create(:course_module, course: course) }
    let!(:lesson_one) { create(:lesson, course_module: course_module, position: 1, due_offset_days: 2) }
    let!(:lesson_two) { create(:lesson, course_module: course_module, position: 2, due_offset_days: 4) }

    it 'creates an enrollment with enrolled_at and goal' do
      enrollment = described_class.new(user: user, course: course, params: { goal: :build_saas }).call

      expect(enrollment).to be_persisted
      expect(enrollment.goal).to eq('build_saas')
      expect(enrollment.enrolled_at).to be_present
      expect(user.lesson_progresses.where(lesson: [lesson_one, lesson_two]).count).to eq(2)
    end

    it 'rejects duplicate enrollment' do
      create(:enrollment, user: user, course: course)

      expect do
        described_class.new(user: user, course: course, params: { goal: :build_saas }).call
      end.to raise_error(Enrollments::Enroller::EnrollmentError, 'You are already enrolled in this course')
    end

    it 'rejects enrollment in unpublished course' do
      unpublished_course = create(:course, published: false)

      expect do
        described_class.new(user: user, course: unpublished_course, params: { goal: :build_saas }).call
      end.to raise_error(Enrollments::Enroller::EnrollmentError, 'Course must be published before enrollment')
    end
  end
end