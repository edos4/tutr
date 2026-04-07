RSpec.describe Enrollments::AccessChecker, type: :service do
  describe '#call' do
    let(:teacher) { create(:user, :teacher) }
    let(:course) { create(:course, :published, creator: teacher) }
    let(:course_module) { create(:course_module, course: course) }
    let(:preview_lesson) { create(:lesson, :preview, course_module: course_module) }
    let(:paid_lesson) { create(:lesson, course_module: course_module, is_preview: false) }

    it 'allows preview lessons to unauthenticated users' do
      result = described_class.new(user: nil, lesson: preview_lesson).call

      expect(result).to eq(accessible: true, reason: nil)
    end

    it 'allows preview lessons to free users' do
      result = described_class.new(user: create(:user, :student), lesson: preview_lesson).call

      expect(result[:accessible]).to be(true)
    end

    it 'allows preview lessons to enrolled users' do
      user = create(:user, :student)
      create(:enrollment, user: user, course: course)

      result = described_class.new(user: user, lesson: preview_lesson).call

      expect(result[:accessible]).to be(true)
    end

    it 'denies paid lessons to unauthenticated users' do
      result = described_class.new(user: nil, lesson: paid_lesson).call

      expect(result).to eq(accessible: false, reason: 'Sign in to access this lesson')
    end

    it 'denies paid lessons to enrolled free users' do
      user = create(:user, :student)
      create(:enrollment, user: user, course: course, paid: false)

      result = described_class.new(user: user, lesson: paid_lesson).call

      expect(result).to eq(accessible: false, reason: 'Upgrade your plan or purchase access to continue beyond preview lessons')
    end

    it 'grants paid lessons to paid enrolled users' do
      user = create(:user, :student)
      create(:enrollment, :paid, user: user, course: course)

      result = described_class.new(user: user, lesson: paid_lesson).call

      expect(result).to eq(accessible: true, reason: nil)
    end

    it 'grants paid lessons to users with an active subscription' do
      user = create(:user, :student, plan: :free)
      create(:enrollment, user: user, course: course, paid: false)
      create(:subscription, user: user, plan: :pro, status: :active, current_period_end: 2.weeks.from_now)

      result = described_class.new(user: user, lesson: paid_lesson).call

      expect(result).to eq(accessible: true, reason: nil)
    end

    it 'grants paid lessons to users who purchased the course' do
      user = create(:user, :student, plan: :free)
      create(:enrollment, user: user, course: course, paid: false)
      create(:course_purchase, user: user, course: course)

      result = described_class.new(user: user, lesson: paid_lesson).call

      expect(result).to eq(accessible: true, reason: nil)
    end

    it 'denies paid lessons to non-enrolled users' do
      user = create(:user, :student)

      result = described_class.new(user: user, lesson: paid_lesson).call

      expect(result).to eq(accessible: false, reason: 'Enroll in this course to continue')
    end
  end
end