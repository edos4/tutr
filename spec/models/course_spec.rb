RSpec.describe Course, type: :model do
  subject(:course) { build(:course) }

  it { is_expected.to belong_to(:creator).class_name('User').with_foreign_key(:created_by_id).inverse_of(:courses) }
  it { is_expected.to have_many(:course_modules).order(:position).dependent(:destroy) }
  it { is_expected.to validate_presence_of(:title) }
  it { is_expected.to validate_presence_of(:description) }
  it { is_expected.to validate_presence_of(:course_content) }
  it { is_expected.to validate_presence_of(:outcome) }
  it { is_expected.to validate_presence_of(:duration_days) }
  it { is_expected.to validate_numericality_of(:duration_days).only_integer.is_greater_than(0) }
  it { is_expected.to define_enum_for(:target_goal).with_values(build_saas: 0, get_job: 1, earn_income: 2).backed_by_column_of_type(:integer) }
  it { is_expected.to define_enum_for(:difficulty).with_values(beginner: 0, intermediate: 1, advanced: 2).backed_by_column_of_type(:integer) }
  it { is_expected.to define_enum_for(:generation_status).with_values(pending: 0, generating: 1, completed: 2, failed: 3).backed_by_column_of_type(:integer) }

  describe '.published' do
    it 'returns only published courses' do
      published_course = create(:course, published: true)
      create(:course, published: false)

      expect(described_class.published).to contain_exactly(published_course)
    end
  end

  describe 'generation status broadcasts' do
    it 'broadcasts editor updates when the generation status changes' do
      persisted_course = create(:course)
      allow(Turbo::StreamsChannel).to receive(:broadcast_replace_to)

      persisted_course.update!(generation_status: :generating)

      expect(Turbo::StreamsChannel).to have_received(:broadcast_replace_to).with(
        [persisted_course, :editor],
        hash_including(
          target: "editor_root_course_#{persisted_course.id}",
          partial: 'admin/courses/editor_root'
        )
      )
    end

    it 'can broadcast editor updates directly for incremental curriculum refreshes' do
      persisted_course = create(:course)
      allow(Turbo::StreamsChannel).to receive(:broadcast_replace_to)

      persisted_course.broadcast_editor_update!

      expect(Turbo::StreamsChannel).to have_received(:broadcast_replace_to).with(
        [persisted_course, :editor],
        hash_including(
          target: "editor_root_course_#{persisted_course.id}",
          partial: 'admin/courses/editor_root'
        )
      )
    end
  end

  describe '.for_editor' do
    it 'conditionally preloads coding questions only for lessons with code output questions' do
      course = create(:course)
      course_module = create(:course_module, course: course, position: 1)
      lesson = create(:lesson, course_module: course_module, position: 1)
      create(:question, :code_output, lesson: lesson, position: 1)
      create(:coding_question, lesson: lesson)

      loaded_course = described_class.for_editor(course.id)
      loaded_lesson = loaded_course.course_modules.first.lessons.first

      expect(loaded_lesson.association(:coding_questions)).to be_loaded
      expect(loaded_lesson.association(:questions)).to be_loaded
    end
  end
end