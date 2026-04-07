RSpec.describe Enrollments::Enroller, type: :service do
  describe '#call' do
    let(:user) { create(:user, :student) }

    it 'creates an enrollment with enrolled_at and goal' do
      course = create(:course, :published)

      enrollment = described_class.new(user: user, course: course, params: { goal: :build_saas }).call

      expect(enrollment).to be_persisted
      expect(enrollment.goal).to eq('build_saas')
      expect(enrollment.enrolled_at).to be_present
    end

    it 'rejects duplicate enrollment' do
      course = create(:course, :published)
      create(:enrollment, user: user, course: course)

      expect do
        described_class.new(user: user, course: course, params: { goal: :build_saas }).call
      end.to raise_error(Enrollments::Enroller::EnrollmentError, 'You are already enrolled in this course')
    end

    it 'rejects enrollment in unpublished course' do
      course = create(:course, published: false)

      expect do
        described_class.new(user: user, course: course, params: { goal: :build_saas }).call
      end.to raise_error(Enrollments::Enroller::EnrollmentError, 'Course must be published before enrollment')
    end
  end
end